const assert = require('node:assert/strict');
const core = require('../web/analysis-core.js');
const {columns, rows} = require('../web/data.json').orders;
const orders = rows.map(r => Object.fromEntries(columns.map((c, i) => [c, r[i]])));
const all = core.aggregate(orders, true);
assert.deepEqual([all.orders, all.eligible, all.late, all.excluded], [96478, 96470, 6534, 8]);
assert.equal((all.rate * 100).toFixed(2), '6.77');
assert.ok(all.median > 0 && all.p90 > all.median);
const r = core.compare(orders, '2018-02', '2018-03', 30);
assert.deepEqual([r.base.late, r.base.eligible, r.next.late, r.next.eligible], [926, 6555, 1328, 7003]);
assert.equal(r.total.change, 402);
assert.equal(r.total.volume.toFixed(1), '63.3');
assert.equal(r.total.rate.toFixed(1), '338.7');
assert.equal(r.total.residual, 0);
assert.equal(r.states.reduce((n, state) => n + state.change, 0), r.total.change);
assert.equal(r.lateOrders.length, r.next.late);
const small = core.compare(orders, '2016-09', '2018-03', 30);
assert.equal(small.base.eligible, 1);
assert.equal(small.base.late, 1);
assert.ok(small.states.every(r => r.sample === 'Small sample'));
const absent = core.aggregate([{sales: 400, eligible: 0, late: 1, delivery_seconds: 5}], true);
assert.deepEqual([absent.sales, absent.rate, absent.late, absent.median], [400, null, 0, null]);
assert.equal(core.bridge(absent, r.next).newState, 1328);
assert.equal(core.bridge(r.next, absent).rateChange, null);
assert.equal(core.bridge(r.next, absent).residual, 0);
const diagnostics = require('../web/analysis-data.json');
assert.equal(diagnostics.source.version, 2);
const expected = new Map();
for (const order of orders) {
  const label = !order.eligible ? 'ineligible' : order.late ? 'late' : 'onTime';
  for (const region of ['all',order.region]) for (const outcome of [label, ...(order.eligible ? ['eligible'] : [])]) {
    const key = [order.month,region,outcome].join('|');
    expected.set(key,(expected.get(key) || 0)+1);
  }
}
for (const [month,region,outcome,stage,valid,missing,invalid,median,p90] of diagnostics.stages) {
  assert.equal(valid+missing+invalid,expected.get([month,region,outcome].join('|')));
  assert.equal(median === null, valid === 0);
  if (valid && stage !== 'promisedToActual') assert.ok(p90 >= median && median >= 0);
}
const singleSeller = new Map();
for (const [month,region,single,multi,unattributed] of diagnostics.sellerPopulations) {
  assert.equal(single+multi+unattributed,expected.get([month,region,'eligible'].join('|')));
  singleSeller.set([month,region].join('|'),single);
}
for (const [month,region,seller,eligible,late] of diagnostics.sellers) {
  assert.match(seller,/^S-[a-f0-9]{10}$/);
  assert.ok(late <= eligible && eligible >= 10);
  const key = [month,region].join('|');
  singleSeller.set(key,singleSeller.get(key)-eligible);
  assert.ok(singleSeller.get(key) >= 0);
}
console.log('Olist decision checks passed');
