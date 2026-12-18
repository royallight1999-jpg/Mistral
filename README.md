# ReentryLab — Foundry Reentrancy Lab

منظومة اختبارات reentrancy للعقود الحديثة: cross-function، read-only، ERC-777 hooks،
stateful invariants مع handler متعدد الدوال، و fork مع flash-loan amplification.

## الأنماط المغطاة

| النمط | العقد المستهدف | الاختبار |
|---|---|---|
| Guard على دالة واحدة فقط | `Vault` (withdraw محمي) | `GuardWorks.t.sol` |
| Cross-function reentrancy | `Vault.claim` (يكتب الحالة بعد الـ call) | `CrossFunctionReentrancy.t.sol` |
| Read-only reentrancy | `Oracle.price` أثناء نافذة `withdraw` المتسخة | `ReadOnlyReentrancy.t.sol` |
| ERC-777 hook reentrancy | `TokenVault` (يركّب الحالة من قيمة قديمة بعد النقل) | `ERC777HookReentrancy.t.sol` |
| Flash-loan amplification | `Vault` على fork حقيقي | `fork/FlashLoanAmplified.t.sol` |
| Stateful invariants | `VaultFixed` | `invariant/ModernInvariantTest.t.sol` |

## التشغيل

```bash
forge install foundry-rs/forge-std
forge build
forge test
```

لتشغيل الاختبارات الثقيلة:

```bash
forge test --match-contract ModernInvariantTest -vvv
FOUNDRY_FUZZ_RUNS=50000 forge test --match-path "test/*" --rerun
```

## وضع الـ Fork (flash-loan)

```bash
MAINNET_RPC_URL=https://<your-rpc> forge test --match-contract FlashLoanAmplifiedTest -vvv
```

من غير `MAINNET_RPC_URL` الاختبار يتخطى نفسه تلقائيًا.

## البنية

```
src/
  Vault.sol            عقد قابل للاستغلال عمدًا (مرجع الثغرات)
  VaultFixed.sol       النسخة المرقّعة — invariants تمر عليها
  Oracle.sol           أوراكل بيقرأ من الحالة — ثغرة read-only
  TokenVault.sol       قفل توكنات ERC-777 — ثغرة hook
  attacks/             عقود الهجوم (probe، cross-function، read-only، hook، flash-loan)
  mocks/MockERC777.sol توكن مبسّط بـ hooks مفعّلة
  interfaces/IVault.sol
test/
  invariant/           Handler متعدد الدوال + 3 invariants
  fork/                Fork mainnet + Balancer flash loan
```

## ملاحظات

- عقود `src` قابلة للاستغلال **عمدًا** لأغراض تعليمية/تدقيق — لا تستخدمها في الإنتاج.
- الـ invariant suite تستهدف `VaultFixed`. وجّهها إلى `Vault` وستفشل فورًا —
  دي طريقتها في إثبات الاكتشاف.
- عمليات النقل في `MockERC777` مشتركة 1:1 مع أعراف ERC-777: `tokensToSend`
  يُستدعى على المُرسِل قبل إضافة الرصيد للمستلِم.
