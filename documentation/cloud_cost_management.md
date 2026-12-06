# Cloud cost management

## Prices used (live Runpod reads, 2026-12-06; they change, so the skill re-reads before every create)
| Resource | Price |
|---|---|
| CPU pod `cpu3g`, 8 vCPU / 32 GB RAM (Secure) | $0.32/hr (+ 80 GB container disk ≈ $0.011/hr) |
| GPU pod RTX PRO 4500 Blackwell 32 GB (Secure) | $0.72/hr (+ 100 GB disk ≈ $0.014/hr) |
| RTX 4090 24 GB | $0.34/hr community, $0.89/hr secure |
| RTX 5090 32 GB | $0.69/hr community, $1.39/hr secure |
| L40S / RTX 6000 Ada 48 GB | $0.74–0.79/hr community, $1.09/hr secure |
| RTX PRO 6000 Blackwell 96 GB | $1.69/hr community, $2.69/hr secure |
| Network volume (not used) | $0.07/GB/month |
| Container disk | $0.10/GB/month while running; $0 when the pod is gone |

## Your cost model: $0 when idle
- Pods exist only while you work. "Save and destroy my lab" terminates them; nothing keeps billing.
- No network volumes, no stopped pods (a stopped pod still bills its disk at $0.20/GB/month).
- Rebuild cost: CPU ≈ 10–15 min ≈ $0.06–0.08; GPU ≈ 20–25 min ≈ $0.25–0.30.

## Example budgets
| Usage | Cost |
|---|---|
| 2 h CPU session | ≈ $0.70 |
| 2 h GPU session | ≈ $1.75 (incl. rebuild) |
| 60-day roadmap (≈ 60 CPU-h + 15 GPU-h + 45 rebuilds) | ≈ $35–45 |
| A 2-hour Isaac Lab training run on an RTX PRO 6000 | ≈ $5.40: ask first, always |

## Habits
1. Always end with **"save and destroy my lab"**. Check: "list my pods" should say none.
2. Turn on **low-balance notifications** in the Runpod console (Billing). You're prepaid; at $0 everything stops.
3. Train headless (`--viz none`) and in short runs first; only scale GPUs when a run is worth it.
4. Prefer Community Cloud GPUs when available (about half the price). The skill tries them.
5. `datasets/` stays on the pod and is not synced back. Keep big data out of the Mac repo, or plan storage separately.

## Actual cost of building this lab (2026-12-06, from the Runpod balance)
| Session | What ran | Cost |
|---|---|---|
| Build day 1 | CPU workstation ~2.5 h + three GPU pods (validation, skill rebuild test) ~1.5 h in total | **$0.64** (balance $129.86 → $129.22) |
| Finishing session | GPU pod for the Isaac tests (see the git log for the date) | see the commit message of that session |

Idle cost between sessions: **$0** (no pods, no volumes).
