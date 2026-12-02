# Severity and confidence

Severity:
- CRITICAL: credible, direct compromise of confidentiality/integrity/availability with broad or privileged impact.
- HIGH: exploitable security boundary failure or sensitive data exposure with material impact.
- MEDIUM: meaningful weakness requiring conditions or limited impact.
- LOW: defense-in-depth issue with limited direct impact.
- INFO: observation or hardening recommendation.

Confidence:
- HIGH: directly supported by code path and clear security invariant violation.
- MEDIUM: strong indication; runtime/configuration context still needed.
- LOW: heuristic, scanner-only signal or incomplete evidence.

Do not infer severity solely from a scanner's numeric score. State assumptions and prerequisites.
