# On-Chain Traffic Violation & Fine System

A decentralized, fully auditable, and transparent smart contract designed for municipal traffic administration. This system eliminates the opacity of traditional traffic fine systems by placing the issuance, contesting, adjudication, and payment of fines on the Ethereum blockchain.

**Author:** Suvam Paul

**License:** MIT

---

## 📖 Project Overview

Traditional municipal fine systems suffer from a lack of transparency—officers issue fines with limited public audit trails, and magistrates resolve disputes behind closed doors. This smart contract introduces a completely public, immutable ledger for traffic violations. 

It implements a strict **Role-Based Access Control (RBAC)** architecture to separate duties among municipal actors while ensuring that citizens can autonomously contest or pay their fines directly on-chain.

### 🌟 Key Features & Security
* **Transparent Lifecycle:** Every violation transitions through strict states: `Issued` ➔ `Contested` ➔ `Upheld` / `Dismissed` ➔ `Paid`.
* **Separation of Duties (SoD):** An Officer cannot be a Magistrate, and a Magistrate cannot adjudicate a fine they issued themselves.
* **Two-Step Admin Transfer:** Prevents accidental loss of administrative control (and locked treasury funds) by requiring the new admin to explicitly accept the role.
* **Cryptographic Authorization:** Only the specified `vehicleOwner` address can contest or pay their specific fine.
* **Time-Locked Contests:** Vehicle owners have a strict 30-day window to contest a fine, enforced by `block.timestamp`.
* **Zero-Value & Existence Checks:** Prevents state-bloat from zero-value fine spam and protects against interacting with non-existent (default) struct data.

---

## 👥 System Roles

1. **Admin (Deployer):** Manages the registration and revocation of Officers and Magistrates. Can withdraw collected fine revenue (ETH) to the treasury.
2. **Officer:** Authorized to issue new traffic violations to vehicle owners.
3. **Magistrate:** Authorized to review and adjudicate (Uphold or Dismiss) contested violations.
4. **Vehicle Owner (Citizen):** Can view their violations, submit a contest reason within 30 days, or pay their valid fines using ETH.

---

## 🚀 How to Test in Remix IDE

This project is built to be run and tested in the [Remix Ethereum IDE](https://remix.ethereum.org/). Follow these steps to simulate the complete lifecycle of a traffic fine.

### 1. Setup & Compilation
1. Open Remix IDE and create a new file named `TrafficSystem.sol`.
2. Paste the smart contract code into the file.
3. Navigate to the **Solidity Compiler** tab (the 'S' icon on the left).
4. Ensure the compiler version is set to `^0.8.0` (e.g., `0.8.20`).
5. Click **Compile TrafficSystem.sol**.

### 2. Deployment
1. Navigate to the **Deploy & Run Transactions** tab (Ethereum logo).
2. Set the **Environment** to `Remix VM (Cancun)`. This provides 15 test accounts with 100 ETH each.
3. Select the **1st Account** from the dropdown. This will be your **Admin**.
4. Click **Deploy**. Expand the deployed contract under "Deployed Contracts".

### 3. Role Assignment (Admin Actions)
*Select the **1st Account (Admin)** to perform these actions.*
1. **Register Officer:** Copy the address of the **2nd Account**. Paste it into the `registerOfficer` function and click **transact**.
2. **Register Magistrate:** Copy the address of the **3rd Account**. Paste it into the `registerMagistrate` function and click **transact**.

### 4. Issue a Violation (Officer Action)
*Switch the Account dropdown to the **2nd Account (Officer)**.*
1. Expand the `issueViolation` function.
2. Enter the following parameters:
   * `vehicleOwner`: Paste the address of the **4th Account**.
   * `vehicleId`: `"WB-01-AB-1234"` (include quotes).
   * `violationType`: `"Speeding"` (include quotes).
   * `fineAmount`: `1000000000000000000` (This is 1 ETH in Wei).
3. Click **transact**. *(You can view the violation by entering `1` into the `violations` mapping button).*

### 5. Contest the Violation (Vehicle Owner Action)
*Switch the Account dropdown to the **4th Account (Vehicle Owner)**.*
1. Expand the `contestViolation` function.
2. Enter `1` for `violationId`.
3. Enter `"I was not driving"` for `reason`.
4. Click **transact**. *(The status is now `1` for Contested).*

### 6. Adjudicate the Violation (Magistrate Action)
*Switch the Account dropdown to the **3rd Account (Magistrate)**.*
1. Expand the `adjudicateViolation` function.
2. Enter `1` for `violationId`.
3. Enter `true` for `uphold` (to uphold the fine) or `false` (to dismiss it). Let's use `true`.
4. Click **transact**. *(The status is now `2` for Upheld).*

### 7. Pay the Fine (Vehicle Owner Action)
*Switch the Account dropdown back to the **4th Account (Vehicle Owner)**.*
1. Scroll to the top of the Deploy panel to the **Value** field. Enter `1` and change the denomination from `Wei` to `Ether`.
2. Scroll down to `payFine`, enter `1` for the `violationId`, and click **transact**.
3. *Notice the 4th Account's balance at the top has decreased by 1 ETH.*

### 8. Withdraw Treasury Funds (Admin Action)
*Switch the Account dropdown to the **1st Account (Admin)**.*
1. Click the `withdrawFines` button.
2. *Notice the 1st Account's balance has increased, collecting the fine revenue.*

---

## 🔒 Two-Step Admin Transfer Guide
To safely transfer admin rights:
1. Current Admin calls `transferAdmin(NEW_ADDRESS)`.
2. The user holding `NEW_ADDRESS` switches to their account and calls `acceptAdmin()`. 
3. Ownership is safely transferred without risk of a typo permanently locking the contract.
