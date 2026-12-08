# Sovereignty — Concept & Build Plan

Dec 5, 2026 · @Someone

## Overview

Sovereignty's goal is to put members' assets (homes, businesses and vehicles) on-chain so that owning them costs less, with fewer intermediaries and fees. It is a KYC-only network built in Rust: verified members jointly own assets through a sovereign trust and pay for property, apps and services on-chain, with physical exchanges and burner cards linking to fiat.

**Web3 in one paragraph.** Web3 is the model where users hold their assets and identity in their own wallets on a shared blockchain, instead of a company holding them in its database. Smart contracts (code on the chain) enforce the rules of ownership, payment and governance.

**Core ideas**

- **Real property on the ledger:** each home is an on-chain record linked to its taxes, HOA fees and liens, with sales and rentals run by smart contracts.
- **Shared ownership:** a sovereign entity holds legal title; members hold tokens representing their shares in it.
- **Two coins:** a stablecoin for payments and a governance coin for decisions, plus one share token per property.
- **Bridge to fiat:** licensed physical exchanges and partner-issued Visa/Mastercard cards that users settle or reload in the app.
- **KYC-only membership:** every wallet belongs to a verified member of the trust, and every member has an equal voice regardless of how much coin or assets they hold.

## Where the chain cuts ownership costs

The chain removes middlemen work (recordkeeping, escrow, collections, payment processing), but government charges, insurance and legal compliance remain. Savings come from automating the work, not from avoiding obligations.

| Cost of owning an asset today | What Sovereignty does | Remaining cost |
| --- | --- | --- |
| Escrow and closing agents | Raise and sale contracts hold funds and release them on conditions | Licensed escrow partner for the fiat leg |
| Title search and ownership records | Ownership history and liens live on the ledger | Government registry fees and stamp duty |
| Property or fleet management | Contracts collect rent, pay fees and split income | Physical upkeep and on-the-ground staff |
| Card and bank payment fees | Member-to-member payments settle on-chain in stablecoin | Card partner fees when spending off-network |
| Late fees and missed renewals | Taxes, HOA dues, registration and insurance pay automatically | The charges themselves |
| Fractional ownership paperwork | Share tokens and pooled purchases replace manual cap tables | Securities compliance per offering |
| Loan servicing | Repayment, interest and collateral run in contracts | Lender licence and appraisals |

- **Measure it:** for each asset type, compare today's total ownership cost against Sovereignty's network fee, so members see the saving.
- **Keep the trust light:** the sovereign entity and per-asset wrappers are a cost too; one parent with standard templates keeps it low.

## Two-country system: USA and Jamaica

Sovereignty launches in the USA first, and from day one members can also register homes, businesses and other assets in Jamaica. One verified identity, one wallet and one vote work across both countries, while each asset is held by a legal wrapper in the country where it sits. This serves members who live, work and own across both, a common case: about two-thirds of Jamaica's remittances come from the USA (69.6% in March 2026, [Bank of Jamaica](https://boj.org.jm/wp-content/uploads/2026/05/Remittance-Bulletin-March-2026.pdf)), and remittances reached US$3.12 billion in fiscal 2025/26 ([JIS](https://jis.gov.jm/diaspora-hailed-for-us3-12b-in-remittances-to-jamaica/)).

| Layer | USA (launch market) | Jamaica (second market) |
| --- | --- | --- |
| Member identity | SSN or ITIN, US-grade KYC provider | TRN plus NIDS card or passport |
| Governance | One Wyoming DUNA for both countries, one person one vote | Same |
| Asset wrapper | Wyoming LLC per property or business | Jamaican company per property or business |
| Title records | County recorder; the LLC holds the deed | National land registry title; the company holds the title |
| Transfer costs | State and county transfer taxes vary | 2% transfer tax on Jamaican land and shares, plus stamp duty ([PwC](https://taxsummaries.pwc.com/jamaica/individual/other-taxes)) |
| Fiat on and off | Licensed US partner (card program, money transmitter) | FSC-licensed VASP partner for conversion, or a Sovereignty licence later |
| Stablecoin | USDC | USDC, converted to JMD at the exchange |

**How a dual-country member is handled**

- **One profile, two countries:** the member record holds citizenships, one or two tax residences, and an ID hash per country.
- **Assets tagged by country:** every asset record names its jurisdiction, wrapper entity and local obligations (property tax, GCT or sales tax, HOA).
- **Tax in both places:** the 1980 US–Jamaica tax treaty gives a credit for tax paid to the other country (Article 24, [treaty text](https://gocodebook.com/library/us/federal/us-tax-treaty-jamaica/article-24)); the tax engine applies both countries' rules and records credits.
- **US reporting on Jamaican holdings:** US persons with stakes in Jamaican companies may need Forms 5471, 8865 or 8858, and FBAR once foreign accounts pass $10,000 ([Taxes for Expats](https://www.taxesforexpats.com/articles/foreign-business/foreign-company-tax-reporting.html)); the app should flag these and export the data.

**Typical journeys**

1. A member in New York pools with siblings in Kingston to buy a family home in Jamaica; the Jamaican company holds the title and share tokens are split among them.
2. The same member pays the Jamaican property tax and utility bills from a US wallet in USDC; a Jamaican partner converts and pays in JMD.
3. A member runs a business in Jamaica and is paid in USDC by US clients; the Jamaican company reports locally and the US owner gets the US forms prepared.
4. Family support: USDC sent to verified relatives in Jamaica, cashed out at a licensed Jamaican exchange.

**Dual residents and citizens**

Members who are residents or citizens of both countries verify with whichever local identity they use day to day, and can add the other later; either way they remain one person with one account and one vote.

- **Choice of ID:** US passport or driver's licence plus SSN, or Jamaican NIDS card or passport plus TRN.
- **Declare everything once:** all citizenships and tax residences are recorded on the profile, whichever ID was used.
- **Cross-country duplicate check:** a person with two passports could otherwise verify twice. Every new ID runs through one shared face-match check across both KYC providers before `verify_member`, and any second ID is linked to the same person hash. Face data needs written consent under state biometric laws and is kept in a vault, never on-chain.
- **US persons:** US citizens are US persons wherever they live, so the profile carries a US-person flag that drives US reporting.
- **Which tax applies:** set by tax residence and the treaty's tie-breaker rules; members confirm their residence each year.

**US business desk for members in Jamaica**

Members living in Jamaica can set up a real US company so they can use Stripe and other US services, with Sovereignty handling the setup and yearly filings through partners. Stripe's own route for founders in unsupported countries is the same: through Atlas, founders anywhere can incorporate a US company, open a US bank account and activate Stripe payments ([Stripe](https://stripe.com/en-cz/global)).

1. Form a Wyoming LLC through a registered-agent partner (matching Sovereignty's other US wrappers), or a Delaware company through Stripe Atlas.
2. Get an EIN without an SSN or ITIN by filing Form SS-4 by fax, mail or phone; fax typically takes 5–15 working days and mail 4–6 weeks ([Stripe guide](https://stripe.com/en-cz/resources/more/how-to-get-an-ein-or-a-tin-while-living-outside-the-us)).
3. Open a US business bank account with a partner bank, then the Stripe account.
4. Record the company on-chain as a business asset: jurisdiction US, owner the Jamaican member.
5. Yearly compliance on a reminder calendar: Form 5472 with a pro forma Form 1120 for a foreign-owned single-member LLC, the state annual report and the registered-agent renewal. A missed Form 5472 carries a $25,000 penalty ([StartupOwl](https://startupowl.com/setup/stripe-unsupported-countries)).

- **No federal ownership filing:** companies created in the US are permanently exempt from FinCEN beneficial-ownership reporting under the August 11, 2026 final rule ([BDO](https://www.bdo.com/insights/tax/fincen-final-rule-permanently-relieves-us-companies-of-beneficial-ownership-reporting-obligations)).
- **Honest disclosure:** the business must be real, and owners' true residence and identity go to Stripe and the bank; the desk never presents a Jamaican resident as US-based.
- **Tax:** whether the company owes US income tax depends on whether it does business in the US; the owner reports in Jamaica, with treaty credits where both apply.
- **Revenue:** the desk can be a paid member service (formation, registered agent, filings), run through licensed partners.

**Launch rule:** members from other countries are not accepted until each new country has a legal wrapper, KYC coverage and a licensed fiat partner.

## Business taxes and family trusts

A Wyoming LLC removes state income tax only for income Wyoming would have taxed; members still owe federal tax and tax in the state or country where they live and operate. For members with several businesses, a revocable living trust that owns a Wyoming holding LLC is the default structure: it changes no taxes but keeps the businesses together and passes them on without probate. As of December 2026.

**What a Wyoming LLC changes**

| Tax | Effect for a member's Wyoming LLC |
| --- | --- |
| Wyoming income tax | None, personal or corporate |
| Wyoming annual fee | Annual report license tax: $60 or $0.0002 per dollar of Wyoming assets, whichever is greater ([Rho](https://www.rho.co/blog/how-to-start-an-llc-in-wyoming)) |
| Home-state tax (US residents) | Unchanged: the member's home state taxes the income, and an LLC operating there registers there too, adding that state's fees ([Swyft Filings](https://www.swyftfilings.com/blog/wyoming-llc-benefits-why-business-owners-choose-wyoming/)) |
| Federal income tax | One owner: reported on the owner's return with self-employment tax. Several owners: partnership return and K-1s. An S-corp election can lower self-employment tax once profits are high enough |
| Sales tax | Owed where customers are, once a state's sales thresholds are passed; some states tax SaaS and digital services |
| Jamaican-resident owner | US income tax only on US-connected business income; Form 5472 every year; income reported in Jamaica with treaty credits |

**Trust types**

| Trust | Income tax | Best for |
| --- | --- | --- |
| Revocable living trust | Grantor trust: ignored for income tax, everything stays on the member's return ([CliftonLarsonAllen](https://www.claconnect.com/en/resources/articles/income-tax-implications-of-grantor-and-nongrantor-trusts)) | Default for members: keeps businesses together, successor trustee takes over without probate |
| Irrevocable non-grantor trust | Own return; top 37% rate on income kept above $16,000 in 2026 ([Bernstein](https://www.bernstein.com/our-insights/insights/2026/articles/help-should-i-switch-trusts-post-obbba.html)) | Estate-tax planning for large estates; pay income out to beneficiaries rather than keeping it |
| Wyoming dynasty trust | Usually built as a grantor trust while the founder lives | Multi-generation family wealth; can last up to 1,000 years, but the trustee or trust company must be in Wyoming ([Financial Advisor](https://www.fa-mag.com/news/making-client-wealth-into-a-family-bank-87652.html)) |

**Where to register**

- **US-resident members:** the living trust is set up under their home state's law; a Wyoming holding LLC owns one LLC per business (or one Wyoming series LLC with a series per business, which is cheaper but not recognised in every state).
- **Physical businesses:** the operating LLC registers in the state where the shop is, whatever the parent's state.
- **Jamaican-resident members:** a US trust stays a US (domestic) trust only if US persons control all substantial decisions ([eCFR §301.7701-7](https://www.ecfr.gov/current/title-26/chapter-I/subchapter-F/part-301/subpart-ECFR5ffaf3310af6b61/section-301.7701-7)); with a Jamaican trustee it becomes a foreign trust with heavy US reporting. Jamaican assets therefore sit in a Jamaican trust or company; US businesses are held directly or by a US trust with a US trustee.
- **Dual residents:** pick the trust's country by who will be trustee; Sovereignty records both and flags the reporting.

![Member → living trust → holding LLC → operating LLCs, mirrored on-chain](images/entity-structure.png)

The trust sits between the member and every company, so control passes to the successor trustee without touching the companies; the chain keeps one record per entity in the same tree.

**What this means for the design**

- **Entity registry:** every trust, holding company and operating company becomes an on-chain record with its parent, owners, roles and tax class.
- **Entities own; people vote:** assets and wallets belong to entities, but only verified people vote, once each.
- **Trustee control:** a trust's wallet is a multisig controlled by its trustees; a successor trustee is pre-registered, so control passes on death without moving assets.
- **Tax roll-up:** the tax engine follows the tree: income from disregarded LLCs and grantor trusts rolls up to the member; partnerships and non-grantor trusts get their own records and K-1 data.
- **Partner service:** trust setup fits the estate-planning lawyer partnership: Sovereignty provides the records and filings, the lawyer drafts the trust.

## Token model

Sovereignty runs four kinds of token, each with one job, so payments stay stable and taxable while governance and ownership stay separate.

| Token | Job | Transferable | Cash-out to fiat | Key rule |
| --- | --- | --- | --- | --- |
| Stablecoin (USD first, JMD later) | Payments, rent, loans, card loads, taxes | Yes, KYC wallets only | Yes, via exchanges and cards | Pegged 1:1, so a payment never creates a gain or loss |
| Governance coin | Votes on fees, new properties, partners, upgrades; staking | Yes, KYC wallets only | Optional | No share of fees or rent, to limit securities risk |
| Property share token (one per property) | A member's share in that property's LLC or trust | Yes, KYC wallets only, with compliance checks | Through sale on the network | Rent and sale income flow here |
| App credits | Paying for apps and services inside the network | No | No | Closed loop: bought with stablecoin, spent only in apps |

- **Stablecoin:** start with an existing regulated coin such as USDC, which partner card programs already support. Issuing your own needs full reserves, audits and a licence (the GENIUS Act in the US).
- **Voting:** KYC allows one vote per verified person rather than per coin, so large holders cannot take over the trust.
- **Fees:** network fees are paid in the stablecoin; part goes to a treasury the governance coin votes on.

## Legal structure

A parent Sovereignty entity owns one LLC or trust per property; that entity holds the real deed, and the chain records who owns shares in it. Courts and land registries deal only with the entity, so the operating agreement is what makes the on-chain ledger legally binding.

**What the wrapper solves**

- **Deed and outside parties:** the entity holds title, pays property taxes and HOA fees, signs leases and buys insurance.
- **Binding ledger:** the operating agreement or trust deed names the on-chain ledger as the official register of members.
- **Contained risk:** one entity per property keeps a lawsuit or default on one home from reaching the others.

**What it adds**

- **Securities law:** passive, income-earning property shares are very likely securities, so each offering needs an exemption or licence and resale may be limited to approved buyers.
- **KYC on every transfer:** only verified wallets can hold or receive shares, enforced in the token contract (ERC-3643 on EVM chains, or a custom Rust module).
- **Admin override:** a hacked wallet, a death or a court order means the entity must be able to freeze or reassign shares, so a trusted operator role exists.
- **Tax and admin per entity:** each entity files returns and issues tax forms to members.

Most jurisdictions do not yet accept a token as a legal transfer of title, so the wrapper stays necessary until a land registry links to the chain directly.

## Property features

Pooled purchases, rentals, sales and fee payments all run as smart contracts against each property's entity; loans come later through a licensed lending partner.

**Pooled purchases**

1. Members pledge stablecoin to a raise contract with a target price and deadline.
2. Target hit: funds go to a licensed escrow partner, which pays the seller in fiat; share tokens are minted to each member pro rata.
3. Target missed: every pledge is refunded automatically.

**Rentals and sales**

- **Rent:** tenants pay in stablecoin; the contract pays taxes, HOA fees and upkeep, then distributes the rest to share holders.
- **Sales:** a full sale runs through the entity and escrow; partial exits are share-token trades between KYC members.
- **Fees and taxes:** property tax and HOA dues are scheduled payments from the property's account, with receipts on-chain.

**On-chain loans**

- **Collateral:** the borrower's property shares are locked in the loan contract until repaid.
- **Repayment:** payments are deducted automatically from the borrower's balance or rent income.
- **Default:** the contract can seize the locked shares, but removing an occupant still goes through the courts, backed by a real legal lien.
- **Constraints:** lender licensing, interest-rate caps, disclosures, appraisal data from a trusted source, and any existing bank mortgage ranking first.

## Businesses and vehicles

Businesses and vehicles follow the same pattern as homes: a legal owner off-chain, an asset record on-chain, and contracts that pay what each asset owes.

| Asset | Who holds legal title | On-chain record | What contracts automate | Main legal issue |
| --- | --- | --- | --- | --- |
| Home | One LLC or trust per property | Deed, taxes, HOA fees, liens | Pooled purchase, rent, sale, fee payments, loans | Securities law for shares; title transfer stays with the registry |
| Business | The business's own company, with members as shareholders | Shares, licences, tax registrations, payroll accounts | Revenue sharing, payroll, supplier payments, tax filings, raising capital from members | Selling business shares to members is a securities offering |
| Vehicle | A vehicle-holding LLC, or the member directly | Title, registration, insurance, fitness certificate, liens | Financing, renewals, insurance premiums, rentals and fleet income splits | Title and registration stay with the motor vehicle authority; insurance must name the legal owner |

- **One registry for all assets:** each record has a type (home, business, vehicle), its legal owner, its obligations and its share token if it is jointly owned.
- **Businesses as merchants:** a registered business can accept the stablecoin and app credits, with tax splits built in.
- **Shared vehicles:** a pooled vehicle or fleet can earn rental or ride income that flows to share holders, with maintenance and insurance paid first.
- **Same safeguards:** KYC on every holder, an admin override for court orders and theft, and a lawyer's sign-off per asset type and country.

## Community resources

Shared resources (energy, water, infrastructure, coastal access) each get their own cooperative or entity, owned by members, with usage paid in stablecoin and decisions made one person, one vote. In Jamaica, what members can own differs by resource: they can own the equipment and the land beside a beach, but the right to sell power or water, or to use the foreshore, needs a licence. As of December 2026.

| Resource | What members can own | Route in Jamaica | Licence or regulator |
| --- | --- | --- | --- |
| Electricity | Solar panels, batteries, microgrids | Self-consumption on site; sell surplus to JPS under net billing (residential up to 10 kW, commercial up to 100 kW); power wheeling lets power made on one property be used at another ([Cadmus factsheet](https://cadmusgroup.com/wp-content/uploads/2024/03/SESR-Jamaica_Factsheet_PV-Licenses-and-Processes.pdf)) | Net billing or wheeling licence; wheeling regulations gazetted, rollout under way in 2026 ([JIS](https://jis.gov.jm/final-preparations-under-way-to-implement-power-wheeling/)) |
| Water | Rainwater systems, tanks, wells, treatment | Rainwater for members' own use; wells and supply to others licensed | Water Resources Authority consent to drill and licence to abstract ([WRA](https://www.wra.gov.jm/resources/forms/)); OUR water supply licence for a community water project ([OUR](https://our.org.jm/wp-content/uploads/2018/05/Application-Requirements-and-Procedures-for-Water-Supply-Licences-Community-Water-Project-revised-2023-December-16-version-5.pdf)) |
| Beach | The land next to the beach, facilities on it | The foreshore and seabed belong to the Crown; owners of adjoining land may use the foreshore for private domestic purposes; commercial use needs a licence ([InforMEA](https://www.informea.org/en/legislation/beach-control-act)) | Beach licence under the Beach Control Act; public access is an active national debate |
| Infrastructure | Internet, EV chargers, generators, tools, community buildings, vehicles | Owned by an entity, rented to members per use | Depends on the asset (telecom, building and business licences) |

**How a shared resource runs on-chain**

- **Ownership:** members fund the resource through a pooled purchase and hold share tokens in its cooperative.
- **Usage:** smart meters report use through signed data feeds; members pay per kWh, litre or hour in stablecoin.
- **Income:** surplus sales (such as net-billing credits) and outside users' fees flow back to members after upkeep and reserves.
- **Access for all:** a basic allowance per member can be funded from the treasury, so members with no shares still benefit.
- **Operator:** a licensed operator or the cooperative itself holds the licences and is responsible for safety and maintenance.

## Community and work marketplace

Sovereignty is community-driven: every verified member has one vote and can earn on the network by trading skills and time, whatever they own. Any member or business can post a work request, and contracts hold payment until the work is accepted.

**Equal voice**

- **One person, one vote:** governance counts verified members, not coin balances, so wealth cannot buy control.
- **Spending limits on power:** proposals that move treasury funds need a member quorum, not a large holder.
- **Earning without capital:** members with no assets can still earn stablecoin, build reputation and later buy into pooled assets.

**How a work contract runs**

1. A member or business posts a request: scope, deadline, budget and optional milestones.
2. Workers apply or accept; the requester picks one and the budget is locked in escrow.
3. The worker delivers each milestone; the requester approves and payment releases automatically, with any tax split recorded.
4. If the two disagree, a dispute goes to a panel of randomly chosen members, who vote on release or refund.
5. Both sides rate each other; ratings build an on-chain reputation tied to the verified identity.

**Design choices**

- **Pay in stablecoin:** workers get a stable, spendable amount, and earnings are easy to report as income.
- **Optional time credits:** an hour-for-hour credit system for neighbourly help, kept closed-loop like app credits.
- **Skills profiles:** verified certificates and licences (electrician, nurse, driver) are attached to the member's identity.
- **Front ends:** existing marketplace apps such as MiNeedHelp could plug into these contracts instead of building their own payments.

**Legal points**

- Earnings are taxable income for workers; the network should issue year-end earnings statements.
- Workers are independent contractors, so contract terms must avoid control that makes the platform their employer.
- Licensed trades still need a licence off-chain; the platform should check it before listing those skills.

## Tax and global work

Work paid in stablecoin or shares is taxable income where the worker lives. Sovereignty lowers the burden through structure (Jamaican share rules, cooperatives, profits interests, time credits), never by relabelling pay. As of December 2026; confirm with a tax advisor in each country.

**What does not work**

- **Calling pay a gift:** in the US, a gift must come from detached and disinterested generosity, and a payment for services is not a gift even if voluntary ([IRS](https://www.stayexempt.irs.gov/pub/irs-wd/03-0025.pdf)). Mislabelled pay has drawn fraud penalties in Tax Court ([Journal of Accountancy](https://www.journalofaccountancy.com/issues/2016/jul/undue-influence-results-in-taxable-income/)).
- **Calling paid work volunteering:** genuinely unpaid work is not taxed, but any pay or credit with a cash value makes it income.

* **Switching to barter:** in the US, both sides report the fair market value of what they receive as income, and trade dollars count the same as real dollars; an organised barter exchange must also file Form 1099-B for members ([IRS](https://www.irs.gov/taxtopics/tc420)). Barter still helps members trade without cash, but not with tax. Only informal, noncommercial swaps of similar services fall outside the barter-exchange rules, which is the time-credit layer.

**Options that do reduce the burden**

| Option | How it lowers tax | Limits |
| --- | --- | --- |
| Jamaican share structure | Jamaica has no capital gains tax; share transfers pay a 2% transfer tax, and new share allotments generally pay none ([PwC](https://taxsummaries.pwc.com/jamaica/individual/other-taxes), [Jamaica Observer](https://www.jamaicaobserver.com/2026/08/05/investing-jamaican-shares/)) | Pay for work is still income; issue new shares rather than transfer existing ones |
| Profits interest (US LLC taxed as a partnership) | A share of future profits granted for work can often be untaxed at grant | US-specific; needs careful drafting |
| Cooperative structure | Patronage dividends returned to members are deductible for the co-op, so profit is taxed once ([The Tax Adviser](https://www.thetaxadviser.com/issues/2017/dec/reducing-taxes-qualified-patronage-dividends.html)) | Only earnings from business with members qualify |
| Time credits for neighbourly help | IRS rulings have treated hour-for-hour time banks as non-barter when hours are not priced against cash ([Community Currencies Law](https://www.communitycurrencieslaw.org/income-tax)) | Must stay hour-for-hour, closed loop and never priced in money; professional services are risky |
| Real volunteering for a nonprofit arm | Unpaid time is untaxed; some out-of-pocket volunteer costs are deductible in the US | No pay of any kind; the nonprofit needs its own exemption |
| Automatic expense tracking | Tools, travel and fees recorded per contract lower each worker's taxable profit | Only genuine business costs count |
| Tax-free thresholds | Many countries, including Jamaica, exempt income below a yearly threshold | Applies per person, not per contract |

**Business-to-business model**

Members who work as registered businesses (sole traders or companies) trade with each other B2B, so each is taxed on profit, not on gross receipts.

- **Deductions:** genuine costs paid on-chain (tools, subcontractors, travel, fees) are recorded per contract and reduce taxable profit.
- **Sales-tax credits:** GCT- or VAT-registered businesses reclaim the tax paid on business inputs, so tax is borne once by the final buyer.
- **Automated books:** every payment carries tax ID, invoice, tax type and category, so the ledger produces ready-to-file accounts.
- **Compliance rules:** related businesses must price work at market rates (arm's length); a business must have real substance; a member who works like an employee for one business cannot be relabelled a contractor.

**Global work rules built into contracts**

- **Tax residence on every KYC profile:** sets withholding, reporting and forms (such as a W-8BEN for foreign contractors paid from the US).
- **Pay type per contract:** stablecoin, new shares, profits interest or time credits, each labelled so the right tax record is produced.
- **Automatic tax reserve:** a share of each payout held back in stablecoin, so share-paid workers can cover tax.
- **Region rules:** shares offered only where an exemption is confirmed; sanctioned countries blocked at KYC.
- **Cross-border services:** VAT reverse charge or GCT applied by the buyer's country where required.

## Payments and fiat

Fiat enters and leaves through licensed physical exchanges and partner-issued cards, and every on-chain payment carries its own tax record. Unlike TikTok's closed-loop coins, Sovereignty's stablecoin is transferable and redeemable, so it is regulated as a virtual asset.

**Physical exchanges**

- Cash or bank funds in, stablecoin out, and the reverse, at licensed locations.
- In Jamaica this is a licensed virtual asset service; the VASP Act, 2026 passed the House on 30 Sep 2026 and the Senate approved the licensing regulations in Oct 2026.

**Burner cards**

- Issued through a card program partner such as Bridge (Stripe) or Nium on Visa or Mastercard, not by Sovereignty directly.
- At a tap, the partner checks the user's stablecoin balance and converts to fiat at the point of sale.
- In-app reload and settle become calls to the partner's system.

**Tax on each transaction**

- Price everything in the stablecoin, so spending never triggers a capital gain.
- Each payment records merchant, tax type and rate (GCT in Jamaica, sales tax or VAT elsewhere) and splits the tax out automatically.
- Receipts and year-end reports are generated for users and merchants.
- App credits stay closed loop, so buying them is a normal taxed sale, as with in-app currencies.

## Technical architecture

Sovereignty starts as contracts on an existing chain and later becomes its own Rust appchain on Polkadot SDK, with each feature as a module behind one KYC registry.

![Sovereignty architecture: apps, chain modules, outside partners](images/architecture.png)

Apps and exchanges sit above the chain; card partners, bridges and the legal entities connect below it, and every module checks the KYC registry before moving a token.

- **Why Polkadot SDK:** written in Rust, ships ready-made asset and governance modules, and supports EVM compatibility so Ethereum wallets and tools work.
- **Interoperability:** bridges to Ethereum carry USDC in and out; EVM compatibility lets share tokens follow ERC-3643.
- **Off-chain services:** KYC provider, appraisal data and the card partner's balance checks connect through signed data feeds.

### Two-coin backend (Rust, Polkadot SDK)

Three custom pallets carry the two-coin system: a KYC registry, one token pallet run as two instances (stablecoin SUSD and governance coin SGOV), and a one-person-one-vote governance pallet with a treasury.

| Pallet | Holds | Key calls | Who can call |
| --- | --- | --- | --- |
| `kyc-registry` | Members (status, country, person hash), verifiers, member count | `add_verifier`, `verify_member`, `suspend_member`, `revoke_member`, `set_country` | Admin origin; licensed KYC verifiers |
| `kyc-token` as SUSD | Balances, total supply, issuers, frozen accounts, reserve attestation | `transfer` (with payment tag), `mint`, `burn`, `attest_reserves`, `freeze`, `force_transfer` | Members; licensed issuers; reserve auditor; admin |
| `kyc-token` as SGOV | Balances, total supply, held deposits | `transfer`, `mint` (grants), `burn` | Members; governance origin |
| `governance` | Proposals, votes, treasury account | `propose`, `vote`, `close` | Verified members; anyone can close after the vote ends |

**Rules enforced in the runtime**

- **KYC on every move:** both coins refuse to send to or from an account that is not a verified, unfrozen member.
- **One person, one account:** the registry keeps a hash of each verified person, so one human cannot verify two voting accounts.
- **Fully backed stablecoin:** SUSD can only be minted while total supply stays at or below the latest reserve attestation from the auditor.
- **One person, one vote:** each verified member gets one vote per proposal; a proposal passes with more ayes than nays and turnout at or above a set share of all verified members.
- **Deposits against spam:** proposing holds an SGOV deposit, returned if the vote reaches quorum.
- **Tax-ready payments:** each SUSD transfer can carry a tag (wages, contractor, sale, rent, distribution, gift) and an invoice hash, emitted in events for the tax engine.

**Stablecoin mint and redeem flow**

1. A member pays fiat at a licensed exchange (an issuer).
2. The issuer calls `mint` to the member; the runtime checks KYC and the reserve cap.
3. To cash out, the member transfers SUSD to the issuer, which pays fiat and calls `burn` on its own balance.
4. The reserve auditor posts `attest_reserves` with the reserve total and a report hash on a set schedule.

**Off-chain Rust services (later):** an indexer that turns tagged events into tax records, a KYC bridge that calls `verify_member` for the provider, and signed meter and price feeds.

Full pallet and service specifications: Backend spec

## Regulatory checklist

Every item below needs sign-off from a lawyer in each launch country before contracts are written; the USA comes first, then Jamaica.

- [ ] VASP licence class for the exchange and custody business in Jamaica (FSC)
- [ ] Money transmitter or equivalent licences for each US state or other market served
- [ ] Securities exemption or licence for property share offerings, plus any resale limits
- [ ] Stablecoin choice: use an existing regulated coin, or a licensed issuer for a JMD coin
- [ ] Card program partner and its country coverage for Jamaica and the US
- [ ] Lending licence or licensed lending partner for on-chain loans
- [ ] Consumer protection rules for loans and foreclosure on a primary residence
- [ ] Template operating agreement that names the ledger as the official member register
- [ ] GCT, sales tax and income tax treatment for payments, rent and payouts
- [ ] KYC/AML provider and the data protection rules for storing identity data

**Open questions**

- Which country hosts the parent entity?
- Does the governance coin need to be sold at all, or only earned and granted?
- Can Jamaica's digital dollar, JAM-DEX, connect as a JMD rail?

## Phased build plan

Launch on an existing chain with the simplest legal feature first, and move to Sovereignty's own Rust chain only once there is real usage.

1. **Foundations:** legal opinions, parent entity, KYC provider, and a testnet of the share token and pooled-purchase contract.
   - Gate: lawyers sign off on the share-token structure.
2. **Pilot property:** one property bought through a pool, with rent distribution and automatic tax and HOA payments, using USDC.
   - Gate: one full rent cycle paid out correctly.
3. **Payments:** app credits, merchant payments with tax splits, and a card program partner for burner cards.
   - Gate: card partner live in at least one market.
4. **Exchanges and governance:** first licensed physical exchange in Jamaica, governance coin and treasury voting.
   - Gate: VASP licence granted.
5. **Own chain:** migrate to a Rust appchain on Polkadot SDK with bridges back to Ethereum.
   - Gate: usage and fees justify running validators.
6. **Lending:** on-chain loans through a licensed lending partner.
   - Gate: lending licence or partner agreement in place.
