# Moving to an address like hello@laolulogic.com

Checked on 24 December 2026: laolulogic.com has no MX, SPF or DMARC record. Mail sent to any address at the domain fails, and nothing tells other servers to reject mail that pretends to come from it. The site therefore shows the Gmail address, which works.

## Now, while there is no mailbox
Two TXT records in Cloudflare (DNS > Records) say that the domain sends no mail. They stop others from sending in its name.

| Type | Name | Content |
|---|---|---|
| TXT | `@` | `v=spf1 -all` |
| TXT | `_dmarc` | `v=DMARC1; p=reject;` |

## When the mailbox is ready
1. **Receive:** Cloudflare > Email > Email Routing. Add `hello@laolulogic.com` and forward it to the Gmail inbox. Cloudflare adds the MX records and an SPF record. Keep only one SPF record: replace `v=spf1 -all`.
2. **Send:** forwarding only receives. To reply as hello@, use a mailbox provider and add the SPF and DKIM records it gives you.
3. **DMARC:** change it to `v=DMARC1; p=none; rua=mailto:hello@laolulogic.com` for two weeks, read the reports, then move to `p=quarantine` and later `p=reject`.
4. **Test both ways:** send to it from an outside account, reply from it, and check that the message shows SPF, DKIM and DMARC as passed.
5. **Only then** change `$EMAIL` at the top of `build.ps1` and rebuild. That one line changes every page, the forms, the structured data and `llms.txt`.
6. The private booking script has its own address. Change it there too, and publish the script again.
