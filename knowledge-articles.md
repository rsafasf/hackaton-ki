# Online Orders Process Book — Knowledge Articles
**Source :** Online Orders Process Book - Training Edition.pptx  
**Articles :** 38  
**Org cible :** hackaton-dgk

---
## 1. Ecommerce Order Flow Overview
**Source :** slides 6-7  
**Résumé :** Once an order is placed on the webshop, it goes through an automatic risk check; approved orders are confirmed and sent to the warehouse for pick & pack, then handed to the carrier for delivery.

**Questions typiques :**
- What happens after a client places an order on the webshop?
- What is the ecommerce order lifecycle?
- In which markets does Acme sell online?
- When is an order sent to the warehouse?

### Description (Internal Knowledge)

Acme Ecommerce serves clients online in 12 markets across two regions: Region 1 (Markets A, B, C, D, E, F), Region 2 (Markets G, H), and other markets (I, J, K, L).

## Facts

**Order lifecycle:**
1. Customer places an order on the webshop.
2. Automatic risk check runs.
 - **Flagged:** order sent to Risk Team for manual review. If pass: order approved. If fail: order cancelled.
 - **Not flagged:** payment authorised -> order confirmed -> confirmation email sent to customer.
3. Warehouse picks and packs the order and hands it over to the carrier.
4. Carrier attempts delivery.
 - **Done:** parcel delivered to customer.
 - **Fail:** parcel returned to warehouse.

**Key statuses in Admin Console:**
- **Open:** order confirmed, fraud process still pending -> invite client to wait.
- **Failed:** payment failed -> invite client to place a new order.
- **Cancelled:** fraud process rejected the order, or item was damaged and cannot be shipped.
- **Completed:** fraud process passed -> order shipped.

---
## 2. Wrapping Options: Eco Box and Premium Box
**Source :** slides 9, 105  
**Résumé :** All webshop orders include a choice of two complimentary wrappings: a Premium Box and an Eco Box; the Eco Box is selected by default for environmental reasons.

**Questions typiques :**
- What wrapping options are available for webshop orders?
- I would like my order to be gift wrapped -- what can I offer the client?
- Is there an eco-friendly wrapping option?
- How does a client choose their wrapping?

### Description (Internal Knowledge)

Acme offers two complimentary wrapping options for all webshop orders.

## Facts

**Premium Box:** The brand's recyclable signature gift box. White case with silver lettering and a delicately tied ribbon. Refined, eco-responsible design.

**Eco Box:** Fully recyclable, made with at least 85% recycled materials. Single-material case; a leaf silhouette reveals the products through transparency. Designed to minimise material use compared to the premium box.

**Conditions:**
- Both options are complimentary.
- The Eco Box is selected by default for environmental reasons.
- The client can change to the Premium Box in their shopping bag before checkout.

## How to

**Steps:**
1. Explain to the client that two types of complimentary wrapping are available: the Premium Box and the Eco Box.
2. Inform the client that they can choose their preferred wrapping in their shopping bag before checkout.

**Key rules:**
- Always remind the client that the Eco Box is the default: they must change it before checking out if they want the Premium Box.
- When placing an Order on Behalf (OOB), select the client's preferred Gift Option during the order process.

---
## 3. Customer Account: Creation and Password Reset
**Source :** slides 11-17, 106  
**Résumé :** Customer accounts can be created and passwords reset in Admin Console under Customer Service Center; clients can also reset their password on the webshop or change it themselves from their account.

**Questions typiques :**
- How do I create a client account in Admin Console?
- A client can't remember their password -- how do I reset it?
- The client receives our emails but says they have no account -- why?
- How can a client change their own password?

### Description (Internal Knowledge)

## Facts

**Password requirements:** 10 characters including at least 1 uppercase letter, 1 lowercase letter, and 1 special character.

**Key information:**
- Clients can subscribe to newsletters without having an account; this is why they do not receive a password reset email when clicking Forgot password if they have no account.
- Password creation and reset can be done in Admin Console or on the webshop.
- Technical issues: escalate to SME.
- After resolving: don't forget the OOB opportunity.

## How to

**Create an account in Admin Console:**
1. Log into Admin Console, select the client's market, go to **Customer Service Center**.

![Admin Console - Customer Service Center navigation](img:slide11_9.png)

2. Click **Find Customer**.

![Find Customer button in Admin Console](img:slide12_9.png)

3. Click **Create Customer** (top right corner).

![Create Customer button top right](img:slide12_10.png)

4. Fill in the client's **Email Address**, **First Name**, **Last Name**; select **preferred language** (for websites with two languages). Do **not** collect opt-in here. Click **Save**.

![Create Customer form in Admin Console](img:slide13_9.png)

5. The client receives an account creation confirmation by email.

**Reset a password on the webshop:**
1. Go to the login page and click **Forgot password**.

![Webshop Forgot Password link](img:slide14_9.png)

2. Enter the email address and click **Send** to receive a reset email.

**Reset a password in Admin Console:**
1. Log into Admin Console, select market, go to **Customers**.
2. Search by name or number (or use **Advanced** filter) -> click **Find**.
3. Click on the customer number or name to open their details.
4. Click **Generate** next to Password -> select **Send Password Update Mail** -> scroll down -> click **Apply**.
5. The client receives an email with their new password.
6. After reset, let the client know they can change it to anything they want from their account.

**Client changes their own password (self-service):**
1. Log into their webshop account -> click **My account**.
2. Find the **Password** section -> click **Edit**.
3. Enter previous password and create a new one.

---
## 4. Delivery Terms: Carriers, Delays and Fees by Market
**Source :** slides 18-20  
**Résumé :** Delivery options, carriers, timelines and fees vary by market; personalized orders require extra preparation time and delivery to PO boxes or non-fixed addresses is not permitted.

**Questions typiques :**
- What are the delivery options for a client in Market A?
- How long does delivery take in Market G?
- Can I deliver to a PO box or a hotel?
- Which carrier delivers in Region 1?

### Description (Internal Knowledge)

## Facts

**Global restrictions:**
- No deliveries to: PO Boxes, Freight Forwarders, non-fixed domiciles (mobile homes, caravans, campsites), or shared addresses without an assignable individual.
- **Hotel deliveries:** decision rests with E-commerce Managers -- do not inform the client beforehand; check with SME first.
- **Personalised/engraved products:** require a longer preparation time. The delivery timeframe only applies once the order has been shipped.

**By market (Region 1):**
- **Market A:** Carrier 1 (Mon-Sat, all of Market A including islands, 3-6 BD from dispatch, free) or Carrier 2 (1-3 BD, 9 EUR).
- **Market B:** Carrier 3 (Mon-Sat, all of Market B excluding overseas territories, next BD, free).
- **Market C:** Carrier 3 (Mon-Sat, 3-6 BD, free) or Carrier 4 (4 EUR if order <120 EUR; free if >=120 EUR).
- **Market D:** Carrier 4 (free).
- **Market E:** Carrier 3.
- **Market F:** Carrier 4.
- **Other Region 1 markets:** Carrier 3.

**By market (Region 2):**
- **Market G:** Three Carrier 5 options (continental Market G addresses only, Mon-Fri): Ground (free, 5-9 BD), 2-Day ($12, 4-7 BD), Express ($16, 2-4 BD). Carrier 5 makes 3 delivery attempts; after 3rd fail: order returned to sender and refunded (no re-shipment). For disgruntled clients: can offer a promo code for free 2nd-day shipping -- transfer case to Order Admin & logistics SME to notify them about the client's experience, but not for the promo code validation yet.
- **Market H:** Standard Carrier 6 (Mon-Fri, 3-6 BD, free, all of Market H except remote regions) or Express Carrier 6 (3-4 BD, $12).

---
## 5. Accepted Payment Methods by Market
**Source :** slide 21  
**Résumé :** Accepted payment methods vary by market and include Card A, Card B, Card C, Wallet A, E-Gift Card, Local Pay, and Pay-Later; availability differs per market.

**Questions typiques :**
- Can a client in Market A pay with a Wallet?
- Which markets accept Pay-Later?
- Does Market G accept Card C?
- What payment methods are available on the webshop?

### Description (Internal Knowledge)

## Facts

Payment methods accepted per market (webshop):

- **Market A (Region 1):** Card A, Card B, Card C, Wallet A, E-Gift Card.
- **Market B (Region 1):** Card A, Card B, Card C, Wallet A, Pay-Later.
- **Market C (Region 1):** Card A, Card B, Card C, Wallet A.
- **Market F (Region 1):** Card A, Card B, Card C, Wallet A, Local Pay, Pay-Later.
- **Other Region 1 markets:** Card A, Card B, Card C, Wallet A.
- **Market G (Region 2):** Card A, Card B, Card C, Wallet A, Pay-Later.
- **Market H (Region 2):** Card A, Card B, Card C, Wallet A, Local Pay.

*Verify against current rate card if in doubt.*

---
## 6. Product Availability Check
**Source :** slides 22-24  
**Résumé :** Product availability can be checked on the webshop (Add to cart = available; Email when in stock = out of stock) and in Admin Console under Products via the product code.

**Questions typiques :**
- Is this product in stock?
- How do I check product availability in Admin Console?
- The client wants to know if the new fragrance is available -- where do I look?
- Can I check availability for a different market?

### Description (Internal Knowledge)

## Facts

- Stock availability is visible on the webshop and in Admin Console.
- Acme has **no visibility** on wholesale, reseller, or store stock.
- **Limited editions** are available within available stock limits only; once exhausted, the product is no longer available.
- **Market E and Region 1 share their stock** (important when checking Admin Console inventory).

## How to

**Check on the webshop:**
1. Search for the product on the webshop.
2. **Add to cart button visible and clickable** -> product available; help the client place the order.
3. **Email when in stock button** -> product out of stock. Ask if the client wants a notification when it's back.

![Webshop product page -- Add to cart vs Email when in stock](img:slide22_9.png)

**Check in Admin Console:**
1. Get the product code from the webshop, the Library, or CRM.
2. Log into Admin Console, select the client's market, go to **Products**.
3. Enter the product code in the search bar -> click **Find**.

![Admin Console - Products search bar](img:slide23_10.png)

4. Click on the product code in the **ID** column.

![Admin Console - Product list with ID column](img:slide24_9.png)

5. Click on **Inventory** tab and check the line for your market (remember: Market E and Region 1 share stock).

![Admin Console - Inventory tab with market lines](img:slide24_10.png)

---
## 7. E-Gift Cards (Market A only)
**Source :** slide 25  
**Résumé :** E-gift cards are available in Market A only (webshop and boutiques); balance and validity can be checked in the Gift Card Portal using the shared CS account.

**Questions typiques :**
- Can a client send an e-gift card?
- How does the e-gift card work in Market A?
- How do I check the balance on a gift card?
- Is the e-gift card valid in boutiques?

### Description (Internal Knowledge)

## Facts

- E-gift cards are **only available and valid in Market A** (webshop + boutiques).
- Three ways to offer an e-gift card:
 1. Email the e-gift card directly to the beneficiary.
 2. Print and hand-deliver the e-gift card.
 3. Invite friends to contribute to the e-gift card until the sending date.
- More information is available on the dedicated page on the webshop.

## How to

**Check the amount or validity of an e-gift card:**
1. Log into **Gift Card Portal** using the shared CS account.
2. Search for the e-gift card using: card number, code, customer email, or transaction number.

---
## 8. Promo Codes: Types, Conditions and Troubleshooting
**Source :** slides 26-30, 45-46  
**Résumé :** There are two types of promo codes: personal automatic codes (single-use) and generic activation codes; if a client's code doesn't work, check it in Admin Console, test it via their account, and provide a replacement from the shared drive if needed.

**Questions typiques :**
- My promo code doesn't work -- what do I do?
- What are the different types of promo codes?
- Can a promo code be used twice?
- How do I give a client a new promo code?

### Description (Internal Knowledge)

## Facts

**Two types of promo codes:**

1. **Automatic promo codes** -- personal & unique, cannot be used twice:
 - Birthday codes
 - Abandoned basket codes
 - Miss you codes

2. **Activation promo codes** -- generic, usable by all clients:
 - Member Days, Special Days, launches, etc.
 - Found on the **Activation plan** on shared drive.

**By market:**
- **Region 1 / Market A:** all activations on dedicated file on shared drive. No cancellation possible after placing the order.
- **Market G:** Promo Code Folder on shared drive. No refund possible after placing the order.

## How to

**Check if a promo code has already been used (Admin Console):**
1. Log into Admin Console, select the client's market -> go to **Orders**.
2. Search for the order number (or use **Advanced** to search by name or email).
3. Open the order -> the promo code appears at the **bottom of the page** as a coupon.

![Admin Console - Orders search](img:slide29_9.png)

![Admin Console - Order detail showing coupon at bottom](img:slide29_10.png)

**Give a new promo code:**
1. Open the promo codes document on shared drive: "Promo codes REGION 1-MARKET A" or "Promo Code MARKET G folder".
2. Select an unused code from the list.
3. Mark the code as **Used** in the Status column.

![Promo codes spreadsheet - Status column](img:slide30_5.png)

**Troubleshoot a promo code (live issue):**
1. Log into the client's account via **CRM Customer Service Center**.
2. Click **Find Customer** -> search by name or email -> click their customer number.
3. Go to **Baskets** -> note the items -> delete the basket.
4. Click **Storefront** -> recreate the basket -> add the promo code.
 - If code works: offer to finalise the order (OOB opportunity).
 - If still not working (checked Activations plan): escalate to SME or ecommerce team via CRM transfer.

---
## 9. Order Outside Ecommerce Delivery Area
**Source :** slide 31  
**Résumé :** If a client is outside the ecommerce delivery area, redirect them to an online boutique if available, the Store Locator, or the Official E-Retail Doors Listings; the Flagship Boutique can exceptionally take orders on a case-by-case basis.

**Questions typiques :**
- A client lives in a country not served by ecommerce -- what can I offer?
- Can the Flagship Boutique place an order for a client outside the delivery zone?
- Where can I find authorised Acme retailers worldwide?

### Description (Internal Knowledge)

## How to

1. Check the webshop to see if there is an online boutique in the client's country.
 - **Online boutique exists:** redirect the client to it.
 - **No online boutique:** use the **Store Locator** to find a point of sale near the client.
2. The **Official E-Retail Doors Listings** lists all of Acme's authorised retailers worldwide.
3. **Exceptional cases:** the Flagship Boutique can place orders for clients outside the ecommerce area. Contact the Boutique via Admin Console transfer; include the client's contact information.

---
## 10. Page Display Issues and Website Slowness
**Source :** slide 33  
**Résumé :** Try to replicate the page display issue; if it appears only for the client, advise clearing cache/cookies or trying a different browser; if unresolved, escalate to the ecommerce team via Admin Console transfer.

**Questions typiques :**
- The client says nothing is loading on the webshop -- what do I do?
- The webshop is slow for the client -- how do I handle this?
- I can't replicate the client's display issue -- should I escalate?

### Description (Internal Knowledge)

## How to

1. **Try to replicate the issue** on your own side.
 - **Same problem:** gather all information and escalate immediately.
 - **No problem on your side:** advise the client to clear cache and cookies, and try a different browser or device.
2. **If the issue persists:** gather all information, escalate to the relevant e-commerce team via Admin Console transfer. Attach a screenshot if possible.

---
## 11. Order On Behalf (OOB)
**Source :** slides 34-40  
**Résumé :** Advisors can place Orders On Behalf (OOB) for clients in Market A and Region 1 via Admin Console by logging into the client's storefront; payment is taken by phone or via Pay by Link.

**Questions typiques :**
- Can I place an order over the phone for a client?
- How do I place an Order On Behalf in Admin Console?
- How does the client pay when I place an OOB?
- Can I do OOB for a corporate sale?

### Description (Internal Knowledge)

## Facts

- OOB and corporate sales are available for **Market A** and **Region 1** clients.
- Corporate sales follow a **different process** (see dedicated Corporate Sales Process Book).
- **Corporate sale routing:** for a Market A order, gather information and inform your SME -- it will be transferred to the Private Clients manager. For a Region 1 or Market G order, gather all necessary information and send it to your SME for validation, then follow the dedicated Process Book.
- **Market I only:** Cash-on-delivery also available (+15 local currency TTC). Carrier contacts client before delivery. Orders can be paid by cash or by card. Failed delivery = returned to warehouse. Recommend a residential or easily accessible delivery address.

## How to

**Place an OOB order:**
1. Log into Admin Console, select the client's market -> click **Customer Service Center**.
2. Click **Find Customer**.
3. Search for the client -> click **Storefront** (opens the webshop already logged into the client's account).
4. Add the product(s) to the cart. Select samples if applicable and apply any promo code.
5. Ask the client which **Gift Options** they wish.
6. Enter the **delivery address** and choose the carrier if applicable.
7. If billing address differs: **uncheck** "Use the same address for delivery and billing" and enter correct billing address.
8. Choose payment method:
 - **Payment over the phone:** client enters card number on their phone keypad (secure).
 - **Pay by Link:** secure link valid 24h sent to the client for a payment page.

**Key rules:**
- Always tick the OOB box in CRM after a successful OOB order.

---
## 12. Login Issues
**Source :** slide 41  
**Résumé :** Check whether the client has an account in Admin Console; if yes, reset their password; if not, help them create one -- clients can receive newsletters without having an account.

**Questions typiques :**
- The client can't log into their account -- what do I do?
- A client receives our emails but can't log in -- do they have an account?
- How do I check if a client has an account?

### Description (Internal Knowledge)

## Facts

- Clients can receive the newsletter **without having an account** -- this is why they may not get a password reset email when clicking Forgot password.
- OOB opportunity after resolving the login issue.

## How to

1. Log into Admin Console -> go to **Customers**.
2. Search for the client by name or number -> click **Find**.
3. **Client found:** reset their password (see *Customer Account: Creation and Password Reset*).
4. **Client not found:** help them create an account (see *Customer Account: Creation and Password Reset*).

---
## 13. Checkout Issues
**Source :** slides 47-48, 114-115  
**Résumé :** Checkout errors are caused by address issues, OOS products, incorrect phone number, or missing 3DS; troubleshoot by replicating via the client's account and escalate if the issue persists.

**Questions typiques :**
- The client gets an error message at checkout -- what should I do?
- What are the reasons why a client can't complete their order?
- Market A: the client can't validate their delivery address at checkout

### Description (Internal Knowledge)

## Facts

**Common reasons for a checkout error:**
- Address issue (Market A: use the address check workaround below)
- Products or samples out of stock
- Incorrect phone number (must be a mobile)
- No 3DS Secure or unverified Wallet A account

## How to

**Standard troubleshooting:**
1. Log into the client's account via **CRM Customer Service Center** -> Find Customer -> click customer number.
2. Go to **Baskets** -> note the items -> delete the basket.
3. Click **Storefront** -> recreate the basket -> try to go to checkout.
 - **Works:** offer to finalise the order (OOB opportunity).
 - **Same error:** take a screenshot and escalate to SME or ecommerce team via CRM transfer.

**Market A -- Address Check Workaround:**
1. Log into the client's account via CRM Customer Service Center -> advance to the delivery address step.
2. Enter correct name, email, phone. For the address, enter the **sample address** shown in the Admin Console prompt.

3. Click **Validate** -> popup appears -> click **Cancel**.

4. Enter the client's real address -- it should now be accepted.

---
## 14. Order Cancellation
**Source :** slides 50-53  
**Résumé :** Order cancellation is not guaranteed; if not yet shipped, contact Order Admin/OPS to attempt cancellation; if already shipped, request a carrier return or advise the client to refuse the parcel.

**Questions typiques :**
- A client wants to cancel their order -- what can I do?
- The order has already shipped -- can I still cancel it?
- How do I request a return to sender for Market G?

### Description (Internal Knowledge)

## How to

1. **Check the order shipping status** in Admin Console.

**A) Order not yet shipped:**
- Contact **Order Admin / OPS team** to ask if cancellation is still possible. It is not guaranteed.

**B) Order already shipped:**
- **Region 1:** request the carrier to return the parcel to the warehouse, OR advise the client to refuse the delivery.
- **Market G -- Return to sender via Carrier 5 portal:**
 1. Log into Carrier 5 **Carrier Portal Manage**.
 2. Enter the tracking number in the search bar -> filter by tracking number.
 3. Click on the tracking number to open the shipment details.
 4. Click **Request Carrier 5 Delivery Intercept**.
 5. Select **Return to sender** -> order will be returned.
 - Important: Carrier 5 may provide a different tracking number. Always note it in the CRM case.

**Key rules:**
- **Never confirm a cancellation to the client.** Always say we will try our best, but it cannot be 100% certain.

---
## 15. Order Status and Shipment Tracking
**Source :** slides 54-63, 57-59  
**Résumé :** Check order and shipping status in Admin Console via Customer Service Center; for detailed tracking, use the Tracking Portal URL (Completed orders only) or the carrier portals directly.

**Questions typiques :**
- What is the status of the client's order?
- How do I track a delivery for a client?
- How do I use Carrier 5 portal to track a Market G delivery?
- Where do I find the tracking number in Admin Console?

### Description (Internal Knowledge)

## Facts

**Order statuses (Admin Console):**
- **Open:** fraud process pending -> invite client to wait.
- **Failed:** payment failed -> invite client to reorder.
- **Cancelled:** fraud process rejected or item damaged.
- **Completed:** fraud process passed -> order shipped.

Tracking Portal URL is only available when order status = **Completed**. When you open the Tracking Portal URL, you are connected to the client's account and will see the same information the client sees.

## How to

**Check order status in Admin Console:**
1. Customer Service Center -> **Find Order** -> open Order details -> check **Order Status** and **Shipping Status**.
2. Click **Attributes** tab -> **Tracking Portal URL** -> open in another window.
3. Click **Shipping Orders** tab to see the tracking number.

**Track with Carrier 1 (Market A):**
Log into Carrier 1 business page (shared CS account) -> Parcel Tracking tool -> enter tracking number -> click parcel number.

**Track with Carrier 2 (Market A):**
Carrier 2 website -> Track -> enter tracking number -> info displays directly.

**Track with Carrier 3 (Region 1 excl. Market D/F, and Market B):**
Go to Carrier 3 website for the concerned market -> enter tracking number. For more details (Region 1): enter delivery postcode.

**Track with Carrier 4 (Market D, C, F):**
Go to Carrier 4 website for the market -> enter tracking number.

**Track with Carrier 5 (Market G) -- Carrier Portal:**
1. Log into Carrier 5 (shared CS account) -> Quick Start -> select Carrier Portal Manage.
2. Filter by: client name, tracking number, or postal code.
3. The results appear at the bottom of the page; click on the tracking number to open delivery details.
4. The status of the delivery and the details will appear. Tabs indicate further packages linked to the same tracking number and the shipment global status.

![Carrier 5 Portal - login and Quick Start](img:slide60_2.png)

![Carrier Portal Manage - search filters](img:slide61_2.png)

**Key rules:**
- If no result in Carrier 5 portal: no shipment linked to the searched information.
- Carrier 1 and Carrier 5 require the shared CS account.

---
## 16. Return Policy: Conditions, Windows and Labels
**Source :** slides 64-66  
**Résumé :** Returns are accepted within a market-specific time window for products in perfect condition (or gently used for Market G); personalised items cannot be returned or refunded.

**Questions typiques :**
- What are the return conditions?
- How long does a client have to return an order?
- Is a prepaid label included in the parcel?
- Can a client return a personalised item?

### Description (Internal Knowledge)

## Facts

**Return conditions (all markets):**
- Product must be returned within the time window from reception date.
- Product must be in **perfect condition** (or gently used in Market G only).
- Acme does **not** refund shipping costs.
- **Personalised items cannot be returned or refunded** (exception: Market B may refund after 6 BD; Market A/Region 1 on a case-by-case basis with SME approval).
- If the return product is opened or used (and cannot be re-commercialised): Acme has the right to refuse the return and may send the item back to the client.
- If the return is refused, the Order Admin/OPS team may ask the CS team to contact the client to inform them of the refund refusal.
- **If the return reason is a damaged product or an allergic reaction:** always accept the return.

**Return windows and label policy by market:**

- **Market A:** 10 days. Unsealed, open or used products not accepted. Prepaid label NOT included; label created via Label Tool by CS.
- **Market B:** 10 days. Client must contact CS to receive a label.
- **Region 1 (most markets):** 10 days.
- **Market H:** 10 days.
- **Market E, I, J, K, L:** 5 days.
- **Market G:** 21 days. Perfect condition or **gently used** accepted. Prepaid label **INCLUDED** in the parcel.

**Return documents received with the parcel:**
- Return form (all markets).
- Return voucher: **Market B and Market G only**.

---
## 17. Change of Delivery Address After Order
**Source :** slide 67  
**Résumé :** Order address modification is not possible on the webshop; options depend on whether the order has shipped and the market, ranging from refusing the parcel to contacting the carrier for a correction.

**Questions typiques :**
- The client wants to change their delivery address after ordering -- is it possible?
- Can I modify the address on a shipped order?
- The client entered the wrong address -- what are the options?

### Description (Internal Knowledge)

## Facts

**Order modification is not possible** for online webshop orders.

## How to

**Main options (always offer):**
1. Advise the client to **refuse the parcel** when delivered -> returned to warehouse -> refund offered (non-personalised orders) or reshipment.
2. Advise the client to **receive the parcel** and then return it to the warehouse.

**Small address amendments (case by case):**
- **Not yet shipped:** contact **Order Admin team** to ask if the address can be amended.
- **Shipped, same ZIP code (Market G only):** contact **Carrier 5 by phone** to try to correct the address -- not guaranteed before delivery.
- **Shipped (Region 1 & Market A):** contact the carrier via **CRM transfer** to try to correct the address.
- **Shipped (Market G only):** request **Return to sender** so the client can place a new order.

---
## 18. Change of Products or Promo Code After Order
**Source :** slides 68-69  
**Résumé :** Product and promo code modifications are not possible on webshop orders once placed; the client can refuse the parcel for a refund or return it after delivery.

**Questions typiques :**
- Can I change the products in an order after it has been placed?
- The client wants to modify their order -- what can I do?
- Can I apply a promo code to an order that has already been placed?

### Description (Internal Knowledge)

## Facts

**Order modification is not possible** for online orders placed on the webshop.

## How to

**Main options:**
1. Advise the client to **refuse the parcel** when delivered -> returned to warehouse -> refund within **6-9 business days** after warehouse receipt.
2. Advise the client to **receive the parcel** and return it via the return form (downloadable from their online account).

**Market G -- additional address amendment options (case by case):**
- Contact Carrier 5 by phone to correct the address (not guaranteed before delivery).
- Request **Return to sender** so the client can place a new order.
- Contact Carrier 5 by phone to request leaving the parcel at a **pickup location**.

---
## 19. Order Return: Refund Process
**Source :** slides 70-73  
**Résumé :** Product exchange is not possible for online orders; for eligible returns, create a prepaid return label and advise the client -- refunds are issued 10 days after warehouse receipt and take up to 6 business days to appear.

**Questions typiques :**
- The client wants to return their order -- what do I do?
- How long does a refund take after a return?
- How do I create a return label for a Region 1 client?
- The client wants to exchange a product -- is that possible?

### Description (Internal Knowledge)

## Facts

- **Product exchange is not possible** for online orders. Advise return for a refund. If they need a different reference, offer to place a new order. Tick the OOB box in CRM if applicable.
- **Refund timing:** issued 10 days after order receipt at the warehouse; can take up to **6 business days** to appear on the client's account.
- **Refund method:** original payment method only.

## How to

**Region 1 / Market A:**
1. Remind the client of return conditions.
2. If eligible:
 - **Region 1:** create a prepaid label via **Label Tool** (return address: C/O Example Logistics, 1 Sample Park).
 - **Market A:** create a prepaid label via Label Tool, OR invite the client to use the prepaid label included in the order, OR recreate a label with Carrier 3 (return address: Example Warehouse, 2 Sample Drive, Sample Town).
3. The warehouse receives the return and assesses product eligibility.
4. If eligible: **Order Admin** issues a credit note and marks it in the **eCom Returns** tracker.
5. The **CS coordinator** issues the refund.

**Market G:**
1. Remind client of return conditions (21 days, perfect or gently used).
2. Invite the client to download the **return form** from their online account (available up to 21 days after order).
3. The **OPS team** issues the refund once the return is received and eligible, and marks it in the **Return Matrix**.

---
## 20. Delivery Fee Refund Requests
**Source :** slide 74  
**Résumé :** Express delivery fees can be refunded if the order was not delivered on time; delivery fees cannot be refunded when the client simply wants to return items.

**Questions typiques :**
- The client's order arrived late and they paid for express delivery -- can I refund the delivery charges?
- Can we refund shipping costs if the client changes their mind?
- How do I request a refund for express delivery fees?

### Description (Internal Knowledge)

## Facts

- **Can refund:** express delivery fees when the order was not delivered on time and the client paid extra for express.
- **Cannot refund:** delivery fees when the client changed their mind and wants to return the items.

## How to

1. Verify the case applies (delayed delivery + client paid express fee).
2. Ask the **Order Admin / OPS team** to issue the refund for delivery fees.
3. **Market A clients:** use the **Delivery Claims file** to request the refund.

---
## 21. Failed Orders and Fraud Cancellations
**Source :** slide 75  
**Résumé :** When an order is cancelled after fraud review, reply based on the cancellation description in Admin Console: NO 3DS (advise 3D Secure enrollment), RISK SHIP (advise new address), other reason (reassure and advise reorder without details).

**Questions typiques :**
- The client's order was cancelled -- what do I tell them?
- What does a NO 3DS cancellation mean?
- The client placed an order but it no longer appears in their account -- what happened?

### Description (Internal Knowledge)

## How to

1. Check the **cancellation description** in Admin Console.
2. Reply to the client accordingly:
 - **NO 3DS:** explain that they need to enrol their card in the **3D Secure** system (advise them to contact their bank for further assistance).
 - **RISK SHIP:** explain that shipments are not possible to the indicated delivery address; advise placing a new order with a different address.
 - **Any other reason:** do **not** provide detailed information. Reassure them they will not be debited, and advise placing a new order while verifying all information.

**Key rules:**
- For additional details on the cancellation, contact the **Fraud Team** via case transfer on CRM.

---
## 22. Invoice Request
**Source :** slide 76  
**Résumé :** Clients can find their invoice directly in their Acme online account; if not accessible, request the invoice from accountancy or your SME.

**Questions typiques :**
- The client wants a copy of their invoice -- where do I find it?
- How do I get an invoice for a client?
- Can the client download their own invoice?

### Description (Internal Knowledge)

## How to

1. Inform the client that they can find a copy of their invoice **directly on their Acme online account**.
2. If the client cannot access it: request the invoice from **accountancy** or your **SME**.

---
## 23. Preparation Errors
**Source :** slides 78-80  
**Résumé :** For preparation errors (wrong order, personalization error, quality issue), apologize, ask for pictures, arrange a prepaid return label, and log the claim -- the process varies by market.

**Questions typiques :**
- The client received the wrong order -- what do I do?
- There is an engraving error on a client's order -- how do I handle it?
- What is the process for a personalization quality issue?

### Description (Internal Knowledge)

## Facts

**Three types of preparation errors:**
1. Error with personalization (engraving, Type B, Custom Bottle).
2. Quality issue with personalization.
3. Wrong order sent to customer.

## How to

**Region 1 (all types):**
1. Apologize and reassure the client.
2. Ask for **pictures of the order and the delivery note** -> send to **Order Admin** via CRM transfer.
3. Send a **prepaid label** to the client.
4. Add the order to the **Delivery Claims file** -> note reshipment or refund preference.
5. CS coordinator gives go/no-go to Order Admin. Track on the file.

**Market B (all types):**
1. Apologize and reassure the client.
2. Ask for pictures -> send to **Market B Logistics team** via CRM transfer.
3. Ask client to use the **prepaid label** to return the order.
4. Market B Logistics team follows up and offers reshipment or refund.
5. If refund: CS coordinator issues it once credit note is created.

**Market G (all types):**
1. Apologize and reassure the client.
2. Send the client an **expedited return label** (1-2 days).
3. Contact the **OPS team** to request a replacement with **overnight shipping**.
4. Share the tracking number promptly and **offer a GWP**.

---
## 24. Missing Samples and Loyalty Gifts
**Source :** slides 81-83  
**Résumé :** Missing samples or loyalty gifts are due to stock availability; apologize, and handle per market -- offer a -15% code or recredit points if unavailable, or contact local OPS for Market B/G.

**Questions typiques :**
- A sample is missing from the client's order -- what do I do?
- The loyalty gift wasn't included -- how do I handle this?
- Can the warehouse send a missing sample separately?

### Description (Internal Knowledge)

## Facts

- Missing samples and gifts are due to stock availability -- this is an exceptional situation.
- **Region 1:** the warehouse is **unable to send samples or gifts separately** from orders.

## How to

**Region 1:**
1. Apologize and explain.
2. If a sample is available at the office: send it.
3. If unavailable and client insists: offer a **-15% promo code** on the next order.
4. If a loyalty gift is missing: recredit the **loyalty points**.

**Market B:**
1. Apologize and explain.
2. Contact the **Market B OPS team** via CRM transfer for a solution.

**Market G:**
1. Apologize and explain.
2. Offer a commercial gesture: **20 loyalty points**.
3. If a loyalty gift is missing: add loyalty points to the client's account.

---
## 25. Market G: Delivery Complaints and Claims Process
**Source :** slides 84-92  
**Résumé :** For Market G delivery complaints (delay, lost parcel, damaged product), gather pictures, create a Carrier 5 claim, log it in the Claims Matrix, and let the OPS team follow up -- Carrier 5 has 8 business days to investigate.

**Questions typiques :**
- It has been 4 days with no delivery news -- what do I do for Market G?
- The Market G client's parcel is lost -- how do I open a claim?
- The parcel arrived damaged in Market G -- what is the process?
- What information do I need to gather for a Carrier 5 claim?

### Description (Internal Knowledge)

## Facts

**Three types of delivery complaints (Market G):**
1. Delivery delay
2. Order not received (lost parcel)
3. Product / packaging damaged

**Required pictures for all cases:**
- Photos of the Carrier 5 box (wet/damaged)
- Photos of the invoice packing slip
- Photos of the product showing the damage (crack, leaking, missing, etc.)
- Photos of the original product packaging
- Batch code if applicable

**Carrier 5 investigation:**
- Carrier 5 contacts the customer within 8 business days (phone, email, or in person).
- If no contact from Carrier 5: provide client with the toll-free number, advise them to call directly.
- After 8 days still open: contact Carrier 5 CS directly.
- **If claim is DENIED:** no replacement or refund.
- **If claim is APPROVED:** OPS team sends replacement + GWP. If product OOS: corresponding refund issued.

## How to

1. Apologize and reassure the client.
2. Gather the required pictures.
3. Check order status in Admin Console and in Carrier 5 Carrier Portal.

**Delivery delay:**
- Inform client of new delivery dates. Check commercial gestures for delay.
- Create a Carrier 5 claim (see *Market G: Carrier 5 Claims Process*).
- Enter claim info in the **Claims Matrix** (Excel, shared drive). Price **excluding taxes**.
- OPS team takes the lead and closes the claim.
- Note: express shipping fees can be refunded if the order is delayed.

**Lost parcel:**
- Create a Carrier 5 claim. Enter in Claims Matrix.
- OPS issues refund or reshipment within **6 business days** after claim closure.

**Damaged product (scratches, broken, opened, incomplete):**
- Create a Carrier 5 claim. Price **excluding taxes**. No need to inform the warehouse.
- Enter in Claims Matrix.

**Quality issue (smell, texture, bottle broken):**
- Transfer case to **Webshop Ops / Consumer Affairs** for analysis.

---
## 26. Sales Product Missing After Delivery
**Source :** slides 88-89  
**Résumé :** Check Admin Console to verify if the product was missing at shipping; if confirmed missing, offer a new order at no charge; if it was shipped, follow the delivery claims process.

**Questions typiques :**
- An item is missing from the client's order -- what do I do?
- The client says a product was not in the parcel -- was it missing at shipping?
- How do I check if an item was missing at preparation?

### Description (Internal Knowledge)

## How to

**Region 1:**
1. Apologize and explain.
2. Check in **Admin Console** and in the **E-commerce Issues file** if the product was missing at shipping.
3. **If missing at preparation:** reassure the client they were not debited; offer to place a new order.
4. **If correctly shipped:** follow the **Delivery Claims Process**.

**Market G:**
1. Apologize and explain.
2. Ask the client to send **pictures of the parcel and the delivery note**.
3. Open a **Carrier 5 Delivery Claim** (8 business days).
4. **Approved:** OPS team sends replacement + GWP. **Denied:** no action.

**Key rules (Market G):** check with the warehouse team the weight of the package at shipment and delivery.

---
## 27. Product Damaged or Broken
**Source :** slides 92-94  
**Résumé :** For damaged products in Market G, open a Carrier 5 claim with pictures; for Market B Custom Bottle damage or engraving issues, escalate to the Market B local team via CRM transfer.

**Questions typiques :**
- The client received a broken product -- how do I handle it?
- The Market B client's Custom Bottle is leaking -- what can I do?
- There is an engraving error on a Custom Bottle (Market B) -- what is the process?

### Description (Internal Knowledge)

## How to

**Market G -- Product damaged (broken, leaking, scratches, incomplete):**
1. Ask for **pictures of the parcel and delivery note**.
2. Open a **Carrier 5 Delivery Claim** (8 business days). Price **excluding taxes**.
3. Enter info in the **Claims Matrix**.
4. **Approved:** OPS team sends replacement + GWP. **Denied:** no action.

**Custom Bottle damaged (Market B):**
- Manage expectations: replacements can take **up to 2 weeks**.
1. Ask for **pictures of the bottle, the packaging, and the delivery note**.
2. Use the **E-Commerce Market B CRM transfer**.
3. Market B team chooses the best option:
 - **A)** Remake at Flagship 1 or Flagship 2 if refill available locally (3-4 BD).
 - **B)** Order from Market A (2-4 weeks).
 - **C (last resort):** client returns bottle for a refund.

**Engraving non-compliant (Market B):**
1. Ask for **pictures of the bottle, packaging, and delivery note** -> ask client to return the bottle.
2. Use the **E-Commerce Market B CRM transfer**.
3. Market B team prepares a new bottle at Flagship 1 or Flagship 2 and ships it.

---
## 28. Back Office: Out-of-Stock Orders
**Source :** slides 96-97  
**Résumé :** When Order Admin notifies of OOS orders via email, contact impacted clients per their directives; for multiple clients, create individual cases linked to the parent case.

**Questions typiques :**
- Order Admin sent an email about an out-of-stock order -- what do I do?
- How do I handle an OOS notification for multiple clients?
- What is the process when a product is out of stock after the order was placed?

### Description (Internal Knowledge)

## How to

1. **Order Admin** sends emails to the shared internal address or CS center email about OOS orders.
2. Read the email carefully and contact impacted clients per Order Admin's directives.
 - **One client:** contact directly from the existing case.
 - **Several clients:** create new cases, setting the initial case as the **parent case**.
3. Keep Order Admin in the loop -- inform them of any client response.

---
## 29. NPAI File: Orders Returned by Carrier
**Source :** slide 98  
**Résumé :** The NPAI file lists orders returned to the warehouse (Market A, Region 1, Market B); check for personalized items before contacting the client, and close the case at D+5 if no response after two contact attempts.

**Questions typiques :**
- An order has been returned to the warehouse -- what is the process?
- What is the NPAI file and how do I use it?
- The client didn't respond to my contact attempt -- when do I close the NPAI case?

### Description (Internal Knowledge)

## Facts

- The **NPAI file** lists all Market A, Region 1 & Market B orders returned to the warehouse -- whether by the client or by a carrier after failed delivery.
- **Personalised orders** cannot be returned for a standard refund (exception: Market B after 6 BD; Market A/Region 1 with SME approval).
- The file must be **consulted daily**.

## How to

1. **Check if the order contains personalized products** before contacting the client.
2. **Check CRM** for an existing case:
 - Open case and client already contacted: note **Y** in column 1 (awaiting response).
3. **No existing contact:** open a new case (Typology: *Online Orders > Back-Office > NPAI file - Carrier Return*) and contact the client.
 - Client responds: note **N** in column 1, then **R** (Refund) or **NE** (New Shipment).
4. **No response:**
 - Leave voicemail + send email after the first call.
 - Contact them a second time. If still no answer: leave another voicemail -> close the case at **D+5** (comment on the NPAI file).

---
## 30. E-Commerce Issues File: Wrong Delivery Address
**Source :** slide 99  
**Résumé :** The E-Commerce Issues file flags orders with address issues before shipping; CS consults it daily, fixes minor errors directly, and contacts clients for complex address corrections.

**Questions typiques :**
- What is the E-Commerce Issues file?
- The logistics team flagged a delivery address problem -- what do I do?
- The client's address has a typo and the order hasn't shipped -- can I fix it?

### Description (Internal Knowledge)

## Facts

- The logistics team completes this document when a delivery address has technical issues before shipping.
- CS must **consult the file daily**.

## How to

1. **Verify the address** on Google Maps.
2. **Minor issue (missing hyphens or spaces only):** enter the corrected address directly in **column P** of the e-commerce issues tab.
3. **Complex issue (address not easily verifiable):**
 - Create a new case and contact the client for the correct address.
 - Mark column P as **"Waiting for answer client"** so the logistics team knows.

---
## 31. Carrier Notifications: Incorrect or Undeliverable Address
**Source :** slides 100-101  
**Résumé :** Carriers notify CS of address issues by email or daily report; always verify the tracking number first, then correct the address after confirming with the client.

**Questions typiques :**
- Carrier 3 sent a list of undeliverable orders -- what do I do?
- How do I handle a Carrier 5 notification for an incorrect address in Market G?
- What do I do if Carrier 4 sends a daily undeliverable report?

### Description (Internal Knowledge)

## Facts

- Always **check the tracking number first** to verify the order has not already been delivered.

## How to

**Carrier 3 (Region 1 excl. Market D/F):**
- Carrier 3 sends emails to the shared CS account.
- Log in to the CSC account -> modify the delivery addresses in Admin Console after confirming with the client.

**Carrier 4 (Market D, C, F):**
- Carrier 4 sends a daily report.
- Contact the client to verify the address.
- Use the **carrier transfer in CRM** to inform the transport team.

**Carrier 5 (Market G):**
- Carrier 5 sends emails to the CS center email address.
- All instructions are in the email -- follow them.

---
## 32. Back Office: Personalisation Confirmation
**Source :** slide 102  
**Résumé :** When Order Admin flags unclear personalisation requests, check CRM for an existing response from the client; if none, contact the client and relay their answer to Order Admin.

**Questions typiques :**
- Order Admin sent an unclear engraving request -- what do I do?
- How do I handle a personalization confirmation request from Order Admin?
- The client's personalisation wish is unclear -- what is the process?

### Description (Internal Knowledge)

## How to

1. **Order Admin** sends emails about unclear or incorrect personalisation requests.
2. Check CRM for an existing case:
 - Open case with correct info from client: inform Order Admin directly.
3. **No open case:** contact the client to verify the personalisation request. Once they respond, relay the correct information to Order Admin.

---
## 33. Fraud Verification Requests
**Source :** slide 103  
**Résumé :** When the Fraud team contacts CS to verify a client or inform of a cancellation, contact the client to verify information or invite them to place a new order.

**Questions typiques :**
- The Fraud team asked me to verify a client's profile -- what do I do?
- An order was cancelled by the Fraud team -- how do I handle it?
- How does the Fraud team communicate with CS?

### Description (Internal Knowledge)

## How to

1. The **Group Fraud team** contacts CS when:
 - They need to verify a client's profile for a pending order.
 - An order was cancelled and CS should invite the client to reorder.
2. Contact the client to:
 - **Verify requested information** (profile verification scenario).
 - **Inform of the cancellation** and invite them to place a new order with CS.

---
## 34. Wallet and Pay-Later Claims
**Source :** slide 104  
**Résumé :** Wallet and Pay-Later delivery claims must be checked biweekly; failing to respond means the client wins automatically -- always respond on the platform and in the CRM case with the available proof.

**Questions typiques :**
- A client opened a Wallet claim -- how do I handle it?
- What happens if I don't respond to a Pay-Later claim?
- How often should I check Wallet and Pay-Later platforms?

### Description (Internal Knowledge)

## Facts

- If CS does not respond to a Wallet or Pay-later claim, **the client wins automatically**.
- **Check both platforms biweekly.**

## How to

1. Log onto the **Wallet** or **Pay-later** platform to check for open claims.
2. Check CRM for an existing case:
 - Open case: respond on the platform that the claim has been taken into account; add proof if available.
3. Respond to the client in the **CRM case** as well; ask them for the necessary documents.
4. If the client does not provide documents: mention this on the Wallet or Pay-later platform.

---
## 35. Market B: Finding Missing Tracking Numbers
**Source :** slides 107-110  
**Résumé :** If a tracking number is missing in Admin Console for Market B, retrieve it via the My Carrier 3 (Market B) platform using the order postcode.

**Questions typiques :**
- The tracking number is not showing in Admin Console for a Market B order -- how do I find it?
- How do I use My Carrier 3 (Market B) to track an order?

### Description (Internal Knowledge)

## How to

1. Log into Admin Console -> select **Market B** -> go to **Orders** -> search the order -> click the **order number**.
2. Go to the **Shipping Orders** tab -> copy the **postcode**.
3. Log into **My Carrier 3 (Market B)** platform (shared CS account) -> click **Deliveries** tab.
4. On the **Search** tab: select **Postcode** in the dropdown -> paste the postcode -> click **Search**.
5. All tracking and delivery information appears at the top of the results page.

---
## 36. Guest Order Tracking (Region 1)
**Source :** slides 111-112  
**Résumé :** Guests can track their Region 1 orders on the webshop by entering their order number, email, and billing ZIP code via the client icon, then clicking Track my order.

**Questions typiques :**
- The client placed an order without an account -- how can they track it?
- How can a guest track their order on the webshop?
- What information does a guest need to track their Region 1 order?

### Description (Internal Knowledge)

## How to

1. Go to the webshop -> click on the **client pictogram** (top right).
2. On the far right, enter: **order number**, **email address**, and **billing ZIP code**.
3. Click **Track my order** to access the tracking page.

---
## 37. Market A: Samples Regulation
**Source :** slide 113  
**Résumé :** In Market A, local regulation forbids offering samples to clients who have not specifically requested them; advisors must wait for the client's request or invite them to ask.

**Questions typiques :**
- Can I offer samples to a Market A client without them asking?
- What is the samples regulation in Market A?
- What do I say to a Market A client who doesn't mention samples?

### Description (Internal Knowledge)

## Facts

- **Only Market A is affected** by this regulation.
- It is **forbidden to offer samples to a client if they did not ask for them**.
- On the Market A webshop, no samples are pre-selected.

## How to

**Advisor speech:**
- **Client requests samples:** 'Thank you for your request. I am delighted to be able to offer you this sample.'
- **Client does not mention samples:** 'New regulations have come into effect to reduce wastage. If you would like to receive samples, please let me know.'

---
## 38. Market G: Carrier 5 Claims Process (Step by Step)
**Source :** slides 116-126  
**Résumé :** To create a Carrier 5 claim, log in to the Claims Dashboard, enter the tracking number and problem type, fill in product and price details (excluding taxes), and submit; then log the claim in the Claims Matrix for OPS follow-up.

**Questions typiques :**
- How do I create a Carrier 5 claim for a damaged or lost parcel?
- How do I close a Carrier 5 claim once it is resolved?
- What information do I need to enter in the Carrier 5 claims dashboard?
- How do I track a Carrier 5 claim after creating it?

### Description (Internal Knowledge)

## How to

**Create a claim:**
1. Log into **Carrier 5 Claims Dashboard** -> click **Add new claim**.

![Carrier 5 Claims Dashboard homepage](img:slide116_2.png)

2. Enter the **tracking number** of the lost or damaged parcel.
3. Select: **I am the shipper of this package**.
4. Select **Damaged** if the parcel is incomplete (items missing) OR arrived damaged (any defect).
5. Select the **problem to report**.

![Carrier 5 - claim form with tracking number and problem type](img:slide117_2.png)

6. Enter **0** if the package is lost; otherwise enter the **number of packages received**.
7. Do **not** add any supporting documents at this stage.
8. Enter **product quantity** and **order price** (**excluding taxes** -- always). Find prices without taxes in Admin Console.
 - Maximum **3 products** per claim. If more than 3: indicate quantities per category (e.g. 1 Category A, 4 Category B, 2 Category C).
9. Select **email** and enter the **CSC email address** -> click **Next** -> claim is created.
10. Click **View my dashboard** to return to the Claims Dashboard. CS can track claims on the dashboard but **cannot modify or update** them.

**Log the claim:**
11. Enter all claim information in the **Claims Matrix** (Excel file, shared drive). Price **excluding taxes**.

![Claims Matrix on shared drive](img:slide123_2.png)

**Close a claim (once Carrier 5 responds):**
1. Carrier 5 sends the **claim result by email** to the CS center email.
2. **Download** the claim result.
3. **Fill in** the information on the claim result form.
4. **Upload** the completed claim result into the Carrier 5 claim case on the portal.

---
