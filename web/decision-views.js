const decisionState = {
  values: {},
  defaults: {},
  value(key) { return this.values[key] ?? this.defaults[key]; },
  read(params) {
    for (const key of Object.keys(this.defaults)) if (params.has(key)) this.values[key] = params.get(key);
  },
  write(params) {
    for (const [key, value] of Object.entries(this.values)) {
      if (value !== this.defaults[key]) params.set(key, value);
    }
  },
  reset() { this.values = {}; },
};

function decisionSelect(key, title, choices) {
  const value = decisionState.value(key);
  return `<label>${esc(title)}<select data-decision="${esc(key)}">${choices.map(([id, label]) =>
    `<option value="${esc(id)}"${String(value) === String(id) ? ' selected' : ''}>${esc(label)}</option>`).join('')}</select></label>`;
}

function bindDecisionControls() {
  const controls = document.querySelectorAll('[data-decision]');
  controls.forEach(control => control.onchange = () => {
    if (control.reportValidity && !control.reportValidity()) return;
    const key = control.dataset.decision;
    decisionState.values[key] = control.value;
    tableState = {};
    tablePage = 0;
    renderContent();
    syncURL();
    document.querySelector(`[data-decision="${key}"]`)?.focus({preventScroll: true});
  });
}

function simpleTable(headings, entries) {
  if (!entries.length) return '<p class="empty">No records in this selection. Change the period or clear the filters.</p>';
  return `<div class="table-scroll decision-table"><table><thead><tr>${headings.map(h =>
    `<th scope="col">${esc(h)}</th>`).join('')}</tr></thead><tbody>${entries.map(([label, ...cells]) =>
    `<tr><th scope="row">${esc(label)}</th>${cells.map(value => `<td>${esc(value ?? 'N/A')}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
}

function decisionBridge(entries, formatter, unit) {
  const bounds = entries.flatMap(([,value,start=0]) => [start,start+value]);
  const min = Math.min(0,...bounds), max = Math.max(1,...bounds), span = max-min;
  return `<div class="table-scroll decision-bridge"><table><thead><tr><th scope="col">Component</th>
    <th scope="col">${esc(unit)}</th><th scope="col">Magnitude</th></tr></thead><tbody>
    ${entries.map(([label, value, start = 0]) => `<tr><th scope="row">${esc(label)}</th>
    <td class="numeric">${esc(formatter(value))}</td><td aria-hidden="true"><span class="decision-bar ${value < 0 ? 'adverse' : ''}"
    style="--decision-width:${Math.abs(value) / span * 100}%;margin-inline-start:${(Math.min(start,start+value)-min) / span * 100}%"></span></td></tr>`).join('')}
    </tbody></table></div>`;
}

const ratioText = value => value == null ? 'N/A' : `${fmt(value * 100, 2)}%`;
const decimal = (key, title, digits = 1) => ({key, title, numeric: true, format: v => v == null ? 'N/A' : fmt(v,digits)});
const ratioColumn = (key, title) => ({key, title, numeric: true, format: ratioText});

Object.assign(decisionState.defaults,{base:'2018-02',next:'2018-03',minimum:'30',evidence:'states'});
let deliveryDiagnostics;
function loadDecisionData(payload) { deliveryDiagnostics = payload; }

function stageEvidence(region, baseline, comparison) {
  const selected = deliveryDiagnostics.stages.filter(r=>r[1]===region && [baseline,comparison].includes(r[0]) && r[2]!=='ineligible');
  const name = {purchaseToApproval:'Purchase to approval',approvalToHandoff:'Approval to handoff',
    handoffToDelivery:'Carrier handoff to delivery',promisedToActual:'Promise to actual (signed)'};
  const days = seconds => seconds===null ? 'N/A' : fmt(seconds/86400,2);
  return panel('Delivery stages','For each stage and period, compare eligible late and on-time orders. Missing timestamps and reversed sequences are excluded per stage. Negative promise-to-actual days indicate early arrival.',
    simpleTable(['Month','Outcome','Stage','Valid','Missing','Invalid','Median days','p90 days'],selected.map(([month,,outcome,stage,n,missing,invalid,median,p90]) =>
      [month,outcome==='late'?'Late':'On time',name[stage],fmt(n),fmt(missing),fmt(invalid),days(median),days(p90)])));
}

function sellerEvidence(region, month, minimum) {
  const sample = deliveryDiagnostics.sellers.filter(r=>r[0]===month && r[1]===region && r[3]>=minimum)
    .map(([, ,seller, eligible, late])=>({seller,eligible,late,rate:late/eligible}));
  const [, , single=0, multi=0, missing=0] = deliveryDiagnostics.sellerPopulations.find(r=>r[0]===month && r[1]===region) ?? [];
  return note('Seller attribution',`${fmt(single)} eligible deliveries involved one seller. The scorecard excludes ${fmt(multi)} multi-seller and ${fmt(missing)} unattributed deliveries. Only sellers with at least ${fmt(minimum)} attributed deliveries appear.`)
    + dataTable(sample,[{key:'seller',title:'Seller reference'},nc('eligible','Eligible orders'),nc('late','Late orders'),ratioColumn('rate','Late rate')],
      'Seller delivery scorecard',`${esc(month)} delivered orders. Seller references are pseudonymous. Review handling and transit before attributing service quality.`, 'late');
}

function deliveryScatter(states) {
  const points=states.filter(r=>r.sample === 'Eligible' && r.nextRate !== null);
  if (!points.length) return '<p class="empty">No state meets the sample threshold in both months.</p>';
  const maxCount=Math.max(...points.map(r=>r.nextEligible)), maxRate=Math.max(.01,...points.map(r=>r.nextRate));
  return `<div class="chart-wrap decision-chart"><svg class="line-chart" viewBox="0 0 620 285" role="img" aria-label="Eligible deliveries and late rate by state. Exact values are in the change scorecard.">
    <line x1="64" x2="576" y1="238" y2="238"/><line x1="64" x2="64" y1="24" y2="238"/>
    <text x="310" y="273" text-anchor="middle">Eligible deliveries</text><text x="67" y="254">0</text>
    <text x="576" y="254" text-anchor="end">${fmt(maxCount)}</text><text x="60" y="23" text-anchor="end">${ratioText(maxRate)}</text>
    <text x="19" y="132" transform="rotate(-90 19 132)" text-anchor="middle">Late rate</text>
    ${points.map(r=>`<circle class="point" cx="${64+r.nextEligible/maxCount*503}" cy="${238-r.nextRate/maxRate*207}" r="4"><title>
      ${esc(r.region)}: ${fmt(r.nextEligible)} eligible, ${ratioText(r.nextRate)}</title></circle>`).join('')}</svg></div>`;
}

function decisionView(view,rows) {
  if (view !== 'delivery-rca') return null;
  const months=[...new Set(orders.map(r=>r.month))].sort(), options=months.map(m=>[m,m]);
  const baseline=decisionState.value('base'), currentMonth=decisionState.value('next');
  const minimum=Number(decisionState.value('minimum'));
  const evidence=decisionState.value('evidence'), region=selection.region || 'all';
  const controls=`<div class="decision-controls">${decisionSelect('base','Baseline month',options)}
    ${decisionSelect('next','Comparison month',options)}${decisionSelect('minimum','Minimum eligible orders per month',[[10,10],[30,30],[50,50],[100,100],[250,250]])}
    ${decisionSelect('evidence','Evidence to review',[['states','State changes'],['orders','Late order evidence'],['stages','Delivery stages'],['sellers','Seller scorecard']])}</div>`;
  if (!months.includes(baseline) || !months.includes(currentMonth) || baseline >= currentMonth) {
    return controls + note('Choose two months in order','The comparison month must come after the baseline month.','risk');
  }
  const {base,next,total,states,lateOrders}=analysisCore.compare(rows,baseline,currentMonth,minimum);
  if (!base.orders && !next.orders) return controls + note('No delivered orders','Select a different state or comparison period.');
  const small=Math.min(base.eligible,next.eligible)<minimum;
  const driver=[['late-rate change',total.rate],['eligible-order volume',total.volume],['a new eligible population',total.newState]]
    .sort((a,b)=>Math.abs(b[1])-Math.abs(a[1]))[0][0];
  const pp=total.rateChange===null ? 'N/A' : `${fmt(total.rateChange*100,2)} pp`;
  const other=small ? `The smaller month has ${fmt(Math.min(base.eligible,next.eligible))} eligible deliveries. Treat the comparison as exploratory.` :
    `${total.change >= 0 ? '+' : ''}${fmt(total.change)} late orders and ${pp} in rate. The largest accounting effect is ${driver}. Investigate affected states before drawing a causal conclusion.`;
  return note(small ? 'Small sample' : 'What changed',other,small?'risk':'') + controls
    + kpis([['Late orders',fmt(next.late),`Baseline ${fmt(base.late)}`],['Eligible deliveries',fmt(next.eligible),`Baseline ${fmt(base.eligible)}`],
      ['Late-delivery rate',ratioText(next.rate),`Baseline ${ratioText(base.rate)}`],
      ['Median and p90 delivery',next.median===null ? 'N/A' : `${fmt(next.median/86400,1)} / ${fmt(next.p90/86400,1)} days`,`${fmt(next.excluded)} missing actual dates excluded`]])
    + panel('Change in late orders','Accounting effects at the total grain. State-stratified effects can differ because the mix of states changed.',
      decisionBridge([['Order volume',total.volume],['Late rate',total.rate],['No baseline population',total.newState],
        ['Net change',total.change]],v=>fmt(v,1),'Order equivalents'))
    + panel('State volume and service quality','Comparison period. Only states meeting the sample threshold in both months appear here. The scorecard retains all states.',deliveryScatter(states))
    + panel('Where to investigate','Sorted by the change in late-order count. A large change can reflect greater delivery volume.',
      bars(states.map(r=>[r.region,r.change,`${ratioText(r.nextRate)} late`]),fmt,'region'))
    + (evidence === 'stages' ? stageEvidence(region,baseline,currentMonth)
      : evidence === 'sellers' ? sellerEvidence(region,currentMonth,minimum)
      : evidence === 'orders'
      ? dataTable(lateOrders,[{key:'id',title:'Order',detail:true},{key:'date',title:'Purchase date'},{key:'region',title:'State'},nc('items','Items'),
          mc('sales','Merchandise value'),{key:'delivery_seconds',title:'Days to delivery',numeric:true,format:v=>fmt(v/86400,1)}],
        'Late order evidence','Eligible late deliveries in the comparison period. Expand an order or export the filtered rows.','delivery_seconds')
      : dataTable(states,[{key:'region',title:'State'},nc('baseEligible','Baseline eligible'),nc('nextEligible','Comparison eligible'),
          ratioColumn('baseRate','Baseline rate'),ratioColumn('nextRate','Comparison rate'),
          {key:'rateChange',title:'Rate change',numeric:true,format:v=>v==null?'N/A':fmt(v*100,2)+' pp'},
          nc('change','Late-order change'),decimal('volume','Volume effect'),decimal('rate','Rate effect'),nc('newState','New state effect'),{key:'sample',title:'Coverage'}],
        'State change scorecard','Use the State filter to inspect a destination, then switch to Late order evidence for its underlying records.','change'))
    + panel('Available delivery evidence','Delivery stages and seller attribution use the original Olist dataset, reconciled against the delivered-order snapshot. Carrier identifiers are unavailable.',
      '<a class="inline-link" href="?view=delivery">Open delivery coverage and scorecard</a>');
}
