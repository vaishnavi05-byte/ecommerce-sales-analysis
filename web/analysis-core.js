const analysisCore = (() => {
  function percentile(sorted, probability) {
    if (!sorted.length) return null;
    const i = (sorted.length - 1) * probability, lo = Math.floor(i);
    return sorted[lo] + (sorted[Math.ceil(i)] - sorted[lo]) * (i - lo);
  }

  function aggregate(rows, durations = false) {
    let sales = 0, eligible = 0, late = 0;
    const seconds = [];
    for (const r of rows) {
      sales += r.sales;
      if (r.eligible) {
        eligible++;
        late += r.late;
        if (durations) seconds.push(r.delivery_seconds);
      }
    }
    seconds.sort((a, b) => a - b);
    return {orders: rows.length, sales, eligible, late, excluded: rows.length - eligible,
      rate: eligible ? late / eligible : null, median: percentile(seconds, .5), p90: percentile(seconds, .9)};
  }

  function bridge(base, next) {
    const change = next.late - base.late;
    const volume = base.eligible ? (next.eligible - base.eligible) * base.rate : 0;
    const newState = base.eligible ? 0 : next.late;
    const rate = change - volume - newState;
    return {baseEligible: base.eligible, nextEligible: next.eligible, baseRate: base.rate, nextRate: next.rate,
      rateChange: base.rate === null || next.rate === null ? null : next.rate - base.rate,
      volume, rate, newState, change, residual: change - volume - rate - newState};
  }

  function compare(rows, baseline, current, minimum) {
    const left = rows.filter(r => r.month === baseline), right = rows.filter(r => r.month === current);
    const base = aggregate(left, true), next = aggregate(right, true);
    const buckets = new Map();
    for (const [side, records] of [left, right].entries()) for (const r of records) {
      if (!buckets.has(r.region)) buckets.set(r.region, [[], []]);
      buckets.get(r.region)[side].push(r);
    }
    const states = [...buckets.entries()].map(([region, [a, b]]) => {
      const x = aggregate(a), y = aggregate(b);
      return {region, ...bridge(x, y), sample: Math.min(x.eligible, y.eligible) < minimum ? 'Small sample' : 'Eligible'};
    });
    return {base, next, total: bridge(base, next), states, lateOrders: right.filter(r => r.eligible && r.late)};
  }
  return {aggregate, compare, bridge, percentile};
})();
if (typeof module !== 'undefined') module.exports = analysisCore;
