"""Validate Olist v2 against the delivered snapshot and export aggregate diagnostics."""

from collections import Counter, defaultdict
import csv
from datetime import datetime
import hashlib
from io import TextIOWrapper
from pathlib import Path
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
SOURCE_HASH = '967e41e04fc306fe604e2a693f488995a8b41e5047418f8a5c8e4abd6deca784'
STAGES = ('purchaseToApproval', 'approvalToHandoff', 'handoffToDelivery', 'promisedToActual')


def rows(archive, name):
    with archive.open(f'olist_{name}_dataset.csv') as stream:
        yield from csv.DictReader(TextIOWrapper(stream, encoding='utf-8-sig', newline=''))


def elapsed(start, end, signed=False):
    if not start or not end:
        return 'missing', None
    seconds = int((end - start).total_seconds())
    if seconds < 0 and not signed:
        return 'invalid', None
    return 'valid', seconds


def percentile(ordered, q):
    if not ordered:
        return None
    pos = (len(ordered) - 1) * q
    i = int(pos)
    return round(ordered[i] + (ordered[min(i+1, len(ordered)-1)] - ordered[i]) * (pos-i), 3)


def build(source):
    assert hashlib.sha256(source.read_bytes()).hexdigest() == SOURCE_HASH, 'Unexpected Olist archive version'
    with ZipFile(source) as archive:
        raw_orders = {r['order_id']: r for r in rows(archive, 'orders')}
        seller_ids = {r['seller_id'] for r in rows(archive, 'sellers')}
        attribution = defaultdict(Counter)
        for item in rows(archive, 'order_items'):
            assert item['seller_id'] in seller_ids and item['order_id'] in raw_orders
            attribution[item['order_id']][item['seller_id']] += 1
    assert len(raw_orders) == 99441
    assert sum(sum(c.values()) for c in attribution.values()) == 112650

    with (ROOT/'data/processed/dashboard_orders.csv').open(encoding='utf-8-sig', newline='') as stream:
        snapshot = list(csv.DictReader(stream))
    delivered = {key for key, r in raw_orders.items() if r['order_status'] == 'delivered'}
    assert delivered == {r['order_id'] for r in snapshot} and len(snapshot) == len(delivered)
    durations, quality, sellers, populations = defaultdict(list), defaultdict(Counter), defaultdict(Counter), defaultdict(Counter)
    for r in snapshot:
        key = r['order_id']
        raw = raw_orders[key]
        purchase, approval, handoff, actual, promise = (datetime.fromisoformat(raw[field]) if raw[field] else None
            for field in ('order_purchase_timestamp', 'order_approved_at', 'order_delivered_carrier_date',
                          'order_delivered_customer_date', 'order_estimated_delivery_date'))
        eligible, late = int(r['delivery_eligible']), int(r['late_order'])
        assert purchase.date().isoformat() == r['purchase_date'] and eligible == bool(actual and promise), key
        assert sum(attribution[key].values()) == int(r['item_count']), key
        if eligible:
            assert late == (actual.date() > promise.date()), key
            assert int(r['eligible_delivery_seconds']) == elapsed(purchase, actual)[1], key
        label = 'late' if late else 'onTime' if eligible else 'ineligible'
        stage_values = (elapsed(purchase, approval), elapsed(approval, handoff),
                        elapsed(handoff, actual), elapsed(promise, actual, signed=True))
        for region in ('all', r['customer_state']):
            scope = (r['purchase_month'], region)
            for stage, (status, seconds) in zip(STAGES, stage_values):
                group = (*scope, label, stage)
                quality[group][status] += 1
                if status == 'valid':
                    durations[group].append(seconds)
            if not eligible:
                continue
            ids = attribution[key]
            if len(ids) != 1:
                populations[scope]['multi' if ids else 'noSeller'] += 1
                continue
            populations[scope]['single'] += 1
            seller = next(iter(ids))
            sellers[scope][(seller, 'eligible')] += 1
            sellers[scope][(seller, 'late')] += late

    result = {'source': {'version': 2, 'sha256': SOURCE_HASH, 'license': 'CC BY-NC-SA 4.0'},
              'stages': [], 'sellers': [], 'sellerPopulations': []}
    for (month, region, label, stage), counts in sorted(quality.items()):
        sample = sorted(durations[month, region, label, stage])
        result['stages'].append([month, region, label, stage, len(sample), counts['missing'], counts['invalid'],
                                 percentile(sample, .5), percentile(sample, .9)])
    for (month, region), counts in sorted(populations.items()):
        result['sellerPopulations'].append([month, region, counts['single'], counts['multi'], counts['noSeller']])
    for (month, region), counts in sorted(sellers.items()):
        for seller, metric in sorted(counts):
            if metric == 'eligible' and counts[seller, metric] >= 10:
                reference = 'S-' + hashlib.sha256(seller.encode()).hexdigest()[:10]
                result['sellers'].append([month, region, reference, counts[seller, metric], counts[seller, 'late']])
    return result
