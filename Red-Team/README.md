# Red Team Notes

### For docs 1

What you were describing is usually called a **field guide** or **runbook** — and yours is now built: a 47-page reference organized the way an operation actually runs, delivered as an editable Word master plus a print-ready PDF of the same content.

- [Red_Team_Network_Operations_Field_Guide.docx](/home/z/my-project/download/Red_Team_Network_Operations_Field_Guide.docx) — the living master copy
- [Red_Team_Network_Operations_Field_Guide.pdf](/home/z/my-project/download/Red_Team_Network_Operations_Field_Guide.pdf) — identical snapshot for printing/desk use

What's inside, in the order you'd work it:

- **Ch 1 – How to Use It** — scope/ground rules, entry-format legend, how to keep it current
- **Ch 2 – Network Quick Checks** — your "things I check" toolbox (ip/ss/dig/tcpdump + Windows equivalents)
- **Ch 3–4 – Recon & Enumeration** — host/port/service work, per-service playbooks (SMB, LDAP, SNMP, DNS, web, NFS, network gear)
- **Ch 5 – Attack Chains** — cred attacks, Responder, relay, impacket, Kerberoasting, plus 4 full recipes (poison→crack→shell, spray→dump, relay→SAM, kerberoast→domain)
- **Ch 6 – Post-Exploitation** — shell upgrades, file transfers, tunnels/pivots, first-commands-per-OS
- **Ch 7 – Remediation Runbook** — 11 finding classes, each with the *why*, the exact GPO/registry/device fix, and the verify command that proves it fixed
- **Appendices** — port table with first-moves, CIDR reference, and a "which tool when" matrix

Every command sits in a copy-paste-ready block with a one-line *what it does* and an *Expect:* line so you can sanity-check results fast.

One note for the .docx: the Table of Contents is field-based — right-click it in Word and choose **Update Field** if you edit the content.

Natural next steps: mark it up with your own go-to flag combos (that's what v1.1 is for), and if you'd like, I can add sections — reporting/evidence capture, wireless, cloud, or a fill-in "what worked" page per engagement.

### For docs 2

Final verification round on the rebuilt files:
Your IoT practice playbook is ready — same visual family as your network field guide, in both formats:

- [IoT_Field_Operations_Playbook.docx](/home/z/my-project/download/IoT_Field_Operations_Playbook.docx)
- [IoT_Field_Operations_Playbook.pdf](/home/z/my-project/download/IoT_Field_Operations_Playbook.pdf)

**47 pages, 8 practice drills on exactly the gear you own:** smart TV (webOS SSAP, Samsung WS token, ADB, Roku ECP), Google Home/Chromecast (cast hijack + phishing overlay, guest mode, BT speaker takeover), and Bluetooth/BLE (bettercap recon, GATT reads/writes, tracking). Plus a 20-minute demo-day run of show with impact statements, severity mapping, evidence capture plans, per-drill restore steps, and a remediation runbook so you can close findings too. All checks passed: 9/9 postcheck, 75 TOC entries verified against real pages, no blank pages or placeholders.

Next step suggestion: start with the Chapter 2 lab setup, then run Drill D1 this week — it takes about 10 minutes. Good luck with the field op.
