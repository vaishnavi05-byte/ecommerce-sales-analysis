# Olist delivery decisions and evidence

Start with **Delivery RCA** and compare February and March 2018. Late deliveries rose from 926 of 6,555 eligible deliveries (14.13%) to 1,328 of 7,003 (18.96%). The change of 402 late deliveries includes approximately 63.3 from eligible delivery volume and 338.7 from the change in late rate. State-level decompositions can allocate those effects differently because state mix changed, while their total change still reconciles. The report covers delivered orders. Eight orders with missing actual delivery timestamps stay in sales but leave the delivery KPI. September 2016 has one eligible delivery and it was late. The monthly evidence retains this month and flags its sample size.

Review destinations in the state scorecard and export eligible late orders for follow-up. Across the full snapshot, São Paulo accounts for 1,820 late deliveries at 4.49% and Rio de Janeiro accounts for 1,495 at 12.11%. Examine São Paulo for volume and Rio de Janeiro for rate, then compare handoff and transit times. Track eligible-order late rate in a pre-agreed pilot and compare equivalent groups before attributing any improvement.

**Delivery stages** measures four elapsed intervals from the original Olist timestamps, grouped by period, destination and late/on-time outcome. Missing endpoints and reversed operational sequences are counted separately per interval. Promise-to-actual time is signed. The late flag continues to compare calendar dates. **Seller scorecard** attributes each eligible order to a single seller only when every item has the same seller. It reports exclusions for multi-seller and unattributed orders, uses pseudonymous seller references and limits the scorecard to sufficiently large samples. Carrier identifiers are unavailable.

## Reproduce

```bash
python scripts/build_web_data.py
node tests/analysis_checks.cjs
python scripts/build_dashboards.py
python scripts/validate_native_source.py
python scripts/verify_native_results.py
python -m http.server 8000 --directory web
```

To rebuild delivery stages and seller summaries, download the [publisher’s Olist archive](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and run `python scripts/build_web_data.py --source-archive /path/to/olist.zip`. The script checks the archive hash and reconciles delivered order keys, item counts, eligibility and lateness against the committed snapshot. The supplemental data contains aggregate observations derived from Olist v2 under CC BY-NC-SA 4.0. The raw archive is external to this repository. Sales use the existing source-value units. The Power BI download remains linked. In an interview, reproduce the March bridge and explain the delivered-order denominator and the single-seller policy.

[Desktop preview](images/decision-view-desktop.png) · [Mobile preview](images/decision-view-mobile.png)
