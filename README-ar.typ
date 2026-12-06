#set page(paper: "a4", margin: (x: 22mm, y: 20mm))
#set text(font: "IBM Plex Sans Arabic", size: 10pt, lang: "ar", dir: rtl)
#set par(leading: 0.78em, justify: true)
#set heading(numbering: none)
#show heading.where(level: 1): set text(fill: rgb("#0F2942"), size: 21pt, weight: "bold")
#show heading.where(level: 2): set text(fill: rgb("#0D706B"), size: 14pt, weight: "bold")
#show heading.where(level: 3): set text(fill: rgb("#0F2942"), size: 11pt, weight: "bold")
#show link: set text(fill: rgb("#0D706B"))
#show raw: set text(font: "Cascadia Mono", lang: "en", dir: ltr, size: 8.5pt)

= SCOPE Lens

*مقيّم نتائج سياسات الدعم وتحديد الأسعار* — تطبيق أصلي لأجهزة Windows لمحاكاة سياسات أسعار الغذاء في الجزائر (تحديد سقف للأسعار، الدعم، تحرير المخزونات الاستراتيجية، والرقابة) للسلع الأساسية، مع تصدير *موجز سياسات بصيغة PDF* جاهز بالعربية والفرنسية والإنجليزية.

#block(
  fill: rgb("#F1F6F7"),
  stroke: (right: 2pt + rgb("#0D9488")),
  inset: 9pt,
)[
  *جميع الأرقام المرفقة بالتطبيق بيانات توضيحية تجريبية.* اختيرت لتبدو معقولة (البطاطا والموز وزيت المائدة)، وهي موسومة بوضوح في الواجهة وفي كل ملف PDF. يمكن تعديلها عبر محرر البيانات داخل التطبيق أو تحديث مجموعة البيانات الأولية — راجع #link(<data>)[تحديث البيانات].
]

== المحتويات

#table(
  columns: (1fr, 1fr),
  inset: 4pt,
  stroke: none,
  [#link(<what-the-app-does>)[1. وظائف التطبيق]], [#link(<running-it>)[2. تشغيل التطبيق]],
  [#link(<six-screens>)[3. الشاشات الست]], [#link(<formulas>)[4. المعادلات]],
  [#link(<economic-model>)[5. آلية عمل النموذج الاقتصادي]], [#link(<architecture>)[6. بنية التطبيق]],
  [#link(<pdf-pipeline>)[7. مسار تصدير PDF]], [#link(<data>)[8. تحديث البيانات (المنتجات والولايات والحالات)]],
  [#link(<translations>)[9. الترجمة والهوية البصرية]], [#link(<tests>)[10. الاختبارات والتحقق]],
  [#link(<project-layout>)[11. بنية المشروع]], [#link(<troubleshooting>)[12. استكشاف الأخطاء وإصلاحها]],
  [#link(<source-code>)[13. الحصول على الشيفرة المصدرية]],
)

= 1. وظائف التطبيق <what-the-app-does>

اختر سلعة، وحرّك عناصر التحكم في السياسة (سقف السعر، الدعم، تحرير المخزون، وشدة الرقابة)، وسيعيد التطبيق حساب ما يلي فورًا:

- كمية الغذاء التي تصل إلى *القناة الرسمية* مقابل ما يتسرب إلى *السوق الموازية*،
- *العجز* (طوابير الانتظار) عند السعر المحدد بسقف،
- *تقدير لسعر السوق الموازية* (تقدير تقريبي وليس حلًا كاملًا لتوازن السوق)،
- *الكلفة المالية* على الدولة (الدعم + لوجستيات المخزون + الرقابة)،
- *التغير في إنفاق الأسر* مقارنة بالسوق الحرة،
- وتقدير *الخسارة الصافية في الرفاه* (DWL).

بعد ذلك يقارن التطبيق أربعة أنظمة للسياسات جنبًا إلى جنب، ويوزّع المخزون الوطني المحدود على الولايات بأفضل صورة، ويعرض حالتي دراسة تاريخيتين من الجزائر. ويمكن تصدير النتائج في موجز سياسات PDF منسق يدعم العربية من اليمين إلى اليسار، أو الفرنسية والإنجليزية.

= 2. تشغيل التطبيق <running-it>

== الخيار A — تثبيت تطبيق Windows (موصى به)

1. افتح `src-tauri\target\release\bundle\msi\SCOPE Lens_0.1.0_x64_en-US.msi` (أعد بناءه أولًا إذا عدّلت الشيفرة؛ راجع التعليمات أدناه).
2. اتبع خطوات التثبيت، ثم شغّل *SCOPE Lens* من قائمة Start.

لا يحتاج التطبيق إلى إنترنت أو خادم أو خدمة قاعدة بيانات؛ فهو يعمل محليًا بالكامل.

== الخيار B — بناء أداة التثبيت بنفسك

المتطلبات: #link("https://nodejs.org")[Node.js] إصدار 20 أو أحدث، و#link("https://rustup.rs")[Rust] (الإصدار المستقر مع MSVC toolchain)، ومتطلبات Tauri على Windows (يأتي WebView2 مثبتًا مسبقًا في Windows 10/11).

```bash
npm install          # once, downloads frontend dependencies
npm run tauri build -- --bundles msi
```

يظهر ملف التثبيت في `src-tauri/target/release/bundle/msi/`.

== الخيار C — وضع المطوّر (إعادة تحميل مباشرة)

```bash
npm run dev          # terminal 1: frontend on http://localhost:1420
cd src-tauri
cargo run            # terminal 2: native window pointing at that server
```

إذا أظهر `cargo run` أن *المنفذ 1420 مستخدم بالفعل* (لأن الطرفية الأولى تشغّله)، فشغّل الغلاف الأصلي من دون أن يطلق Tauri خادم الواجهة الأمامية:

```bash
cd src-tauri
cargo run --no-default-features
```

== الخيار D — معاينة في المتصفح فقط (من دون Rust)

```bash
npm run dev
```

افتح http://localhost:1420. تعمل الواجهة في المتصفح باستخدام نسخة TypeScript مطابقة لمحرك Rust؛ ويُنزّل تصدير PDF الملف مباشرةً بدلًا من فتح مربع حوار الحفظ.

= 3. الشاشات الست <six-screens>

#table(
  columns: (1.05fr, 3.95fr),
  inset: 6pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*الشاشة*], [*وظيفتها*],
  [*محاكي السياسات التفاعلي*], [اختيار السلعة، وقراءات المعايرة، وعناصر التحكم بالسياسة، والإعدادات السريعة، ومؤشرات الأداء الحية، ورسم العرض والطلب والتقنين مع تظليل العجز ومنطقة خسارة الرفاه، وأشرطة القنوات الرسمية والموازية.],
  [*مقارنة أربعة سيناريوهات*], [معايرة واحدة وأربعة أنظمة (من دون تدخل / سقف فقط / سقف مع تحرير مخزون / دعم مباشر) في جدول واحد، مع تحليل حساسية النتائج لمرونة العرض والطلب بأسلوب مخطط الإعصار.],
  [*محسّن تحرير المخزون للولايات*], [أدخل ميزانية المخزون الوطني بالطن؛ ثم توزّع برمجة خطية الكمية على الولايات لتقليل العجز المرجّح بالأولوية وكلفة النقل. يعرض التطبيق الكميات المخصصة وغير الملباة ومؤشر الكفاءة لكل ولاية. ويمكن تعديل العجز وتكاليف النقل والأولويات في الجدول.],
  [*دراسات حالة جزائرية*], [إعادة عرض حالتين: ارتفاع سعر الموز بعد تحديد سقفه (أبريل 2025)، وسقف البطاطا في الخريف. ينقل زر "تحميل إلى المحاكي" معايرة الحالة وسياستها إلى المحاكي لتجربة بدائل أخرى.],
  [*المنهجية والمعادلات*], [عرض كامل للنموذج باستخدام معادلات KaTeX، ومعاني المعاملات، والنطاقات المرجعية للمرونة، والقيود المعروفة بصراحة.],
  [*محرر البيانات*], [تعديل معايرة المنتجات وتفاصيلها ومدخلات محسّن الولايات ودراسات الحالة. تُحفظ التغييرات على هذا الجهاز، مع استيراد نسخ JSON الاحتياطية وتصديرها لنقلها.],
)

يضم الشريط العلوي *مبدّل اللغة (AR / FR / EN)* وزر *تصدير موجز السياسات (PDF)*. عند اختيار العربية، يتحول اتجاه التطبيق كله إلى اليمين-إلى-اليسار، بما في ذلك الرسوم والجداول.

= 4. المعادلات <formulas>

== توازن السوق الأساسي من دون تنظيم

دالتا طلب وعرض بمرونة ثابتة (لوغاريتمية خطية)، وتُعايران حول سعر مرجعي مرصود $P_0$ وكمية مرجعية $Q_0$.

#align(center)[
  $ Q_d(P) = Q_0 (P / P_0)^(epsilon_d), quad Q_s(P) = Q_0 (P / P_0)^(epsilon_s) $
]

#align(center)[
  $ P_"eff" = min(P^*, P_(c,"ret")) + S, quad Q_"total" = Q_s(P_"eff") + Delta Q_"stock" $
]

== العرض المنظّم والتقنين

عندما يكون سقف السعر أدنى من كلفة الإنتاج مضافًا إليها هامش الربح، يحجب الموردون جزءًا من الكمية عن القناة الرسمية. وترتفع النسبة المحوّلة $theta$ مع ضغط الهامش، وتنخفض أسيًا مع شدة الرقابة $mu$.

#align(center)[
  $ theta = 1 - exp(-alpha dot (max(0, C_0 (1 + m_0) - P_(c,"ret")) / C_0) dot (1 - mu)^beta) $
]

#align(center)[
  $ Q_"reg" = (1 - theta) Q_"total", quad Delta Q_"shortage" = max(0, Q_d(P_(c,"ret")) - Q_"reg") $
]

== التقدير السعري للسوق الموازية

يقدّر النموذج سعرًا للسوق الموازية بالاستناد إلى الطلب غير الملبّى والكمية المحوّلة المقدّرة وعلاوة مخاطر الرقابة. وهذا تقدير تقريبي، وليس حلًا لتوازن السوق.

#align(center)[
  $ P_"par" = P_(c,"ret") dot (1 + Delta Q_"shortage" / (Q_"par" + delta))^(1 / abs(epsilon_d)) dot (1 + kappa mu) $
]

#align(center)[
  $ Q_"par" = theta Q_"total" $
]

*قيد مهم:* تُحسب المعادلة حتى عندما تكون الكمية المحوّلة المقدّرة صفرًا (`Q_par = 0`). عندها قد ينتج النموذج سعرًا مرتفعًا جدًا اعتمادًا على العجز وعامل تخميد الكميات الصغيرة وحدهما. ويُحَدّ الناتج عند *1,000,000 DZD/kg* كإجراء وقائي عددي. هذا الحد ليس توقعًا ولا سعرًا واقعيًا؛ ويجب اعتبار النتائج الشديدة، وخصوصًا بلوغ الحد، إشارة إلى أن هذا التقدير التقريبي تجاوز نطاق استخدامه.

== الرفاه والمالية ومؤشرات الأسر

تجمع النفقات الحكومية كلفة الدعم والمخزون وكلفة الرقابة التربيعية. ويُحسب متوسط السعر على الأسر بترجيح سعري القناتين بحسب الكمية؛ أما DWL فتجمع مثلث هاربرغر مع الهدر الناتج عن ريع السوق الموازية.

#align(center)[
  $ G = S dot Q_"total" + c_"stock" dot Delta Q_"stock" + c_"enf" dot mu^2 $
]

#align(center)[
  $ P_"avg" = (Q_"reg" dot P_(c,"ret") + Q_"par" dot P_"par") / (Q_"reg" + Q_"par"), quad text("DWL") = 1/2 (P_"par" - P_c) Delta Q_"shortage" + (P_"par" - P_c) Q_"par" $
]

== جدول الرموز والوحدات

#table(
  columns: (1fr, 3fr, 1.5fr),
  inset: 5pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*الرمز*], [*المعنى*], [*الوحدة*],
  [$P_0$], [السعر المرجعي المرصود], [`DZD/kg`],
  [$Q_0$], [الكمية المرجعية المرصودة], [`t`],
  [$epsilon_d$], [مرونة الطلب السعرية (سالبة)], [—],
  [$epsilon_s$], [مرونة العرض السعرية (موجبة)], [—],
  [$C_0$], [كلفة الإنتاج أو الاستيراد للوحدة], [`DZD/kg`],
  [$m_0$], [هامش الربح التنافسي المعتاد], [—],
  [$mu$], [شدة الرصد والرقابة], [`[0, 1]`],
  [$theta$], [النسبة المحوّلة إلى السوق الموازية], [`[0, 1]`],
  [$Delta Q_"stock"$], [تحرير المخزون الاستراتيجي], [`t`],
  [$S$], [الدعم لكل وحدة], [`DZD/kg`],
)

#block(
  fill: rgb("#F1F6F7"),
  inset: 8pt,
)[
  *النطاقات المرجعية الشائعة للمواد الغذائية الأساسية:* مرونة الطلب بين $-0.1$ و$-0.6$؛ ومرونة العرض في الأجل القصير بين $0.05$ و$0.8$.
]

= 5. آلية عمل النموذج الاقتصادي <economic-model>

منحنيات توازن جزئي ذات مرونة ثابتة، معايرة عند النقطة المرجعية `(p0, q0)`:

```text
Demand:  Qd(p) = q0 · (p / p0)^eps_d        (eps_d < 0)
Supply:  Qs(p) = q0 · (p / p0)^eps_s        (eps_s > 0)
Free market: p* = p0, q* = q0
```

*عند وجود سقف ملزم لسعر التجزئة `p_c < p*`:*

1. سعر المنتج الفعلي = `p_c + subsidy`؛ والكمية الإجمالية المتاحة `Q = Qs(p_c + subsidy) + stock_release`.
2. *ضغط الهامش* هو مقدار انخفاض السقف عن سعر المنافسة الشامل للكلفة وهامش الربح `c0·(1+m0)`. كلما زاد الضغط وضعفت الرقابة `mu`، زادت الكمية التي يحولها الموردون إلى السوق الموازية: `theta = 1 − exp(−alpha · squeeze · (1−mu)^beta)` (وتساوي صفرًا عند غياب ضغط الهامش).
3. الكمية الرسمية `q_reg = (1−theta)·Q`؛ والكمية الموازية `q_par = theta·Q`.
4. *العجز* = `max(0, Qd(p_c) − q_reg)`.
5. *تقدير سعر السوق الموازية* يستخدم الطلب غير الملبّى والكمية المحوّلة وعامل تخميد الكمية الصغيرة `delta` وعلاوة مخاطر الرقابة `kappa·mu`: `p_par = p_c · (1 + shortage/(q_par + delta))^(1/|eps_d|) · (1 + kappa·mu)`.

هذا السعر تقدير تقريبي وليس حلًا لتوازن السوق. وتُحسب قيمته حتى عندما `q_par = 0`؛ وتُحَدّ القيم الكبيرة عند *1,000,000 DZD/kg* لمنع الانفلات العددي. هذا الحد إجراء وقائي برمجي فقط، وليس تقديرًا واقعيًا؛ فلا تفسّره على أنه توقع معقول للسعر.

*الكلفة المالية* (مليون DZD) = `subsidy·(q_reg+q_par)/1e6 + c_stock·stock_release + c_enf·mu²`. ويقارن *تغير إنفاق الأسر* بين `p_avg·Q` (متوسط السعر المرجّح للقناتين) والإنفاق الأساسي `p*·Qd(p*)`. أما *DWL* فتساوي مثلث هاربرغر على العجز مضافًا إليه الهدر الناتج عن ريع الكمية المحوّلة.

*محسّن الولايات* — مسألة برمجة خطية (محلّل مكتوب بلغة Rust، من دون مكتبات DLL خارجية):

```text
minimize  Σ_w [ priority_w · 0.5 · (deficit_w − alloc_w) + transport_w/1000 · alloc_w ]
subject to  Σ alloc_w ≤ total_stock,   0 ≤ alloc_w ≤ deficit_w
```

أي إعطاء الأولوية للولايات التي يكون فيها أثر الطن غير الملبّى أكبر، مع مراعاة كلفة التوصيل.

يجب أن تبقى المعادلات متطابقة في موضعي تنفيذها:

- *Rust (المصدر المعتمد داخل التطبيق):* `src-tauri/src/model/market.rs`, `scenarios.rs`, `optimizer.rs`
- *نسخة TypeScript (للمتصفح والاستجابة الفورية لعناصر التحكم):* `src/engine.ts`

= 6. بنية التطبيق <architecture>

```text
┌────────────────────────── Tauri v2 native window ──────────────────────────┐
│  React 18 + TypeScript + Tailwind (src/)                                   │
│   • SimContext holds commodity / calibration / policy state                │
│   • sliders recompute outcomes locally via src/engine.ts (60 fps)          │
│   • comparison / sensitivity / optimizer / PDF call Rust commands          │
│                │ invoke() IPC (JSON serde structs)                         │
│  Rust backend (src-tauri/src/)                                             │
│   • model/  : market, scenarios, optimizer, presets  (the economics)       │
│   • pdf.rs  : printpdf-based Policy Brief generator (AR/FR/EN)             │
│   • main.rs : #[tauri::command] surface + dialog plugin                    │
└────────────────────────────────────────────────────────────────────────────┘
```

أوامر Rust المتاحة للواجهة (`src-tauri/src/main.rs`):

#table(
  columns: (1.5fr, 3.5fr),
  inset: 5pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*الأمر*], [*الغرض*],
  [`get_commodities`], [إعدادات السلع (المعايرة ومقترحات السياسات الأولية)],
  [`get_wilayas`], [قائمة الولايات الافتراضية (العجز / النقل / الأولوية)],
  [`run_simulation`], [معايرة وسياسة واحدة ← النتائج],
  [`compare_scenarios`], [الأنظمة الأربعة],
  [`sensitivity`], [قيم مرونة منخفضة وأساسية ومرتفعة لمخطط الإعصار],
  [`optimize_wilayas`], [توزيع المخزون عبر البرمجة الخطية],
  [`export_pdf`], [إنشاء بيانات PDF من تقرير مترجم بالكامل],
  [`write_pdf`], [كتابة البيانات في المسار المحدد في مربع حوار الحفظ],
  [`get_logo_asset`], [العثور على ملف الشعار لترويسة PDF],
  [`load_scope_data` / `save_scope_data`], [تحميل تعديلات بيانات المستخدم وحفظها],
)

يلفّ `src/api.ts` كل أمر ببديل يعمل في المتصفح باستخدام `src/engine.ts`؛ لذا تعمل الواجهة نفسها مع الغلاف الأصلي أو من دونه.

= 7. مسار تصدير PDF <pdf-pipeline>

1. *تجهيز التقرير في الواجهة الأمامية* (`src/useExportPdf.ts` و`src/pdfReport.ts`): تكون كل التسميات مترجمة مسبقًا، وتُنسّق الأرقام عبر `Intl` وفق اللغة المحددة، ويحوّل مخطط العرض والطلب إلى خطوط ومستطيلات وتسميات متجهية موحّدة القياس. وتزيل أداة تنقية المحارف ما لا يدعمه الخط المضمّن (علامة السالب Unicode، والأرقام السفلية، وعلامات اتجاه النص غير المرئية).
2. *إنشاء PDF في Rust* (`src-tauri/src/pdf.rs`) باستخدام `printpdf`: صفحات A4، وخط *IBM Plex Sans Arabic* مضمّن بوزنيه العادي والعريض، وألوان الهوية (كحلي وأزرق مخضر وكهرماني)، وشعار في الترويسة، وجداول للمعاملات والنتائج، ورسم متجهي، وشبكة للأنظمة الأربعة، وقسم للمنهجية، وأرقام الصفحات وتذييلها. وتفصل فواصل الصفحات العناوين عن انقطاع محتواها.
3. *تشكيل العربية يدويًا* لأن `printpdf` يرسم المحارف كما هي: `arabic_reshaper` (وصل الحروف) ← `unicode-bidi` (إعادة ترتيب العرض) ← *عكس اتجاه المحارف المتقابلة* داخل مقاطع RTL (كي تظهر أقواس `(طن)` باتجاهها الصحيح) ← الرسم من اليسار إلى اليمين. وتعكس الصفحات العربية الهوامش وأعمدة الجداول وموضع الشعار.
4. *مربع حوار الحفظ* (`tauri-plugin-dialog`) ← يكتب `write_pdf` الملف في الموقع المختار. وفي المتصفح العادي يُنزّل ملف PDF مباشرة.

= 8. تحديث البيانات (المنتجات والولايات والحالات) <data>

استخدم *محرر البيانات* في الشريط الجانبي لتعديل المنتجات ومدخلات محسّن توزيع المخزون على الولايات ودراسات الحالة. تُحفظ التغييرات في مجلد بيانات التطبيق وتُستخدم في المحاكي والمحسّن والمقارنة ودراسات الحالة. استخدم *تصدير نسخة احتياطية* أو *استيراد JSON* لنقل البيانات بين الأجهزة. يبقى `data/scope-data.json` مجموعة البيانات الأولية، ويمكن تعديله يدويًا؛ ويتطلب تضمين التغييرات اليدوية في الملف إعادة بناء التطبيق. توثّق كتلة `_README` الحقول.

يحتوي الملف على ثلاث قوائم:

- `products` — السلع الظاهرة في قوائم المحاكي والمقارنة وPDF.
- `wilayas` — صفوف محسّن تحرير المخزون.
- `cases` — بطاقات دراسات الحالة؛ ويعمل خيار "تحميل إلى المحاكي" تلقائيًا.

يتحقق المحرر من صحة البيانات قبل حفظها، ويوفر خيار استعادة البيانات الأولية. تحفظ معاينة المتصفح التغييرات في التخزين المحلي؛ أما التطبيق الأصلي فيحفظها ضمن مجلد بيانات التطبيق.

== 8.1 إضافة منتج

انسخ كتلة منتج موجود، وألصقها في نهاية قائمة `products`، ثم عدّلها:

```json
{
  "id": "tomatoes",
  "name": { "en": "Tomatoes", "fr": "Tomates", "ar": "طماطم" },
  "price": 90,
  "quantity": 30000,
  "cost": 55,
  "ceiling": 70,
  "subsidy": 15,
  "stock_release": 2000
}
```

الحقول المطلوبة هي `id` و`name` و`price` (DZD/kg) و`quantity` (بالطن) و`cost` (DZD/kg). أما البقية فاختيارية ولها قيم افتراضية موثقة: `demand_sensitivity` (−0.4)، و`supply_sensitivity` (0.6)، و`markup` (0.2)، و`ceiling` (⅔ من السعر)، و`producer_ceiling` (0)، و`subsidy` (0)، و`stock_release` (0)، و`advanced` (`alpha` بقيمة 3 و`beta` بقيمة 2 و`delta` بقيمة 100 و`kappa` بقيمة 0.1، وهي معاملات ضبط السوق الموازية). يمكن إدخال الاسم بلغة واحدة فقط؛ ويستخدم التطبيق الترجمات الأخرى عند الحاجة.

*استبدال الأرقام التجريبية ببيانات رسمية:* عدّل `price` و`quantity` وفق أسعار السوق والكميات المرصودة (مثل نشرات ONILEV أو الوزارة)، واستند في المرونات إلى تقديرات منشورة أو تحليل خاص بك، وفي `cost` و`markup` إلى حسابات كلفة الاستيراد أو الإنتاج. التزم بالوحدات: *DZD/kg، والطن، ومليون DZD*. توجد شارة الواجهة ("Illustrative data…") ضمن `app.badge` في القواميس الثلاثة؛ غيّرها عندما تصبح بياناتك رسمية.

== 8.2 إضافة ولاية

```json
{ "id": "tlemcen", "name": { "en": "Tlemcen", "fr": "Tlemcen", "ar": "تلمسان" }, "deficit": 2000, "transport": 20, "priority": 0.8 }
```

الحقول المطلوبة هي `id` و`name` و`deficit` (بالطن). أما `transport` (DZD/kg، وقيمته الافتراضية 10) و`priority` (من 0 إلى 1؛ وكلما ارتفعت زادت أولوية الخدمة، والقيمة الافتراضية 0.8) فاختياريان. يمكن إضافة الولايات الـ58 بهذه الطريقة؛ ويتعامل المحسّن معها بسهولة.

== 8.3 إضافة دراسة حالة

```json
{
  "id": "tomatoes-summer-2026",
  "product": "tomatoes",
  "date": { "en": "July 2026" },
  "title": { "en": "Summer 2026 tomato ceiling" },
  "body": { "en": "What happened, in one or two sentences." },
  "facts": [ { "text": { "en": "Ceiling of 70 DZD/kg" }, "status": "verified" } ],
  "calibration": { "demand_sensitivity": -0.5 },
  "policy": { "ceiling": 70, "monitoring": 0.3 }
}
```

يجب أن تطابق قيمة `product` معرّف منتج في الملف نفسه. وتستبدل `calibration` أي حقل للمنتج في هذه الحالة فقط (بما في ذلك `advanced.delta` وما شابه). أما `policy` فتحدد قيم عناصر التحكم المحمّلة (`ceiling` و`producer_ceiling` و`subsidy` و`stock_release` و`monitoring` من 0 إلى 1؛ احذف `ceiling` لعدم فرض سقف). وحالات `facts` هي `verified` (مرسوم رسمي) أو `press` (معلومة صحفية).

== 8.4 القيم الافتراضية والتكاليف ونطاقات عناصر التحكم

- نقاط الارتكاز المقترحة للسياسة هي حقول `ceiling` و`producer_ceiling` و`subsidy` و`stock_release` لكل منتج في ملف البيانات.
- كلفة لوجستيات المخزون `c_stock` (مليون DZD/طن) ومقياس كلفة الرقابة `c_enf` (مليون DZD): القيم الافتراضية في `src/state/SimContext.tsx` (`DEFAULT_POLICY`) و`src/data.ts` (الحالات)؛ ونطاقات عناصر التحكم في `src/views/SimulatorView.tsx`.
- عقوبة العجز التي يستخدمها المحسّن: `SHORTAGE_PENALTY_PER_T` في كل من `src-tauri/src/model/optimizer.rs` و`src/engine.ts` (يجب أن تتطابق القيمتان).

== 8.5 بعد تعديل البيانات

يجب أن يظل الملف بصيغة JSON صحيحة (علامات اقتباس وفواصل وأقواس متطابقة). وإذا تلف، فسيعرض التطبيق رسالة واضحة عند بدء التشغيل. للتحقق وتجهيز الإصدار:

```bash
npx tsc --noEmit                 # frontend type check
cd src-tauri && cargo test       # engine + data + PDF contract tests
```

بعدها أعد بناء أداة التثبيت أو أعد تشغيل وضع التطوير. وإذا عدّلت ما يؤثر في PDF (بنية البيانات المرسلة أو الترجمات)، فحدّث ملفات الاختبار المرجعية أولًا؛ راجع القسم 9.

= 9. الترجمة والهوية البصرية <translations>

- *اللغات:* `src/i18n/en.json` و`fr.json` و`ar.json`. تتبع القواميس بنية المفاتيح نفسها؛ ويعرض التطبيق مسار المفتاح إذا غابت الترجمة. ويحوّل العربية اتجاه التخطيط تلقائيًا (`dir="rtl"`)، بما يشمل مواضع الرسوم وعكس محتوى PDF.
- *إضافة لغة:* انسخ قاموسًا، وترجم النصوص، ثم سجّل اللغة في `src/i18n/index.tsx`.
- *الشعار:* ضع `logo.png` (أو `.svg` أو `.jpg`) في `src-tauri/assets/logo/` لاستخدامه في ترويسة PDF. مكوّن شعار الواجهة هو `src/components/AppLogo.tsx`، وأيقونات النافذة والمثبّت في `src-tauri/icons/` (تُعاد تهيئتها بالأمر `npm run tauri icon <png>`).
- *خطوط PDF:* في `src-tauri/assets/fonts/` (وزنا IBM Plex Sans Arabic العادي والعريض، ويُضمّنان وقت البناء). عند استبدال الخط، تحقّق من دعم الحروف العربية والأرقام وعلامات الترقيم.
- *الألوان:* ثوابت لوحة الألوان أعلى `src-tauri/src/pdf.rs` وفي `src/index.css` وإعداد Tailwind (كحلي `#0F2942`، وأزرق مخضر `#0D9488`، وكهرماني `#D97706`).

= 10. الاختبارات والتحقق <tests>

```bash
cd src-tauri
cargo test          # 13 tests: market behaviour, optimizer, scenarios, PDF generation
```

تتضمن اختبارات PDF *اختبار توافق الواجهة الأمامية*: تُحفظ حمولات التقارير الحقيقية التي ينشئها كود TypeScript (`src/pdfReport.ts` وقواميس اللغات) في `src-tauri/tests/fixtures/report-ar.json` و`report-fr.json`، ثم تمرر إلى أداة التسلسل والعرض في Rust؛ لمنع أي اختلاف صامت بين الواجهة والخلفية.

أعد إنشاء الملفات المرجعية بعد تعديل `src/pdfReport.ts` أو `src/useExportPdf.ts` أو الترجمات:

```bash
npx esbuild scripts/gen-pdf-fixture.mts --bundle --format=esm --platform=node --outfile=scripts/gen-pdf-fixture.bundle.mjs
node scripts/gen-pdf-fixture.bundle.mjs
del scripts\gen-pdf-fixture.bundle.mjs
```

تنشئ الاختبارات أيضًا ملفات PDF نموذجية في مجلد الملفات المؤقتة (`scope-lens-fixture-ar.pdf` و`scope-lens-fixture-fr.pdf` وغيرها) لمعاينتها بصريًا.

فحوص الواجهة الأمامية: `npx tsc --noEmit` لفحص الأنواع، و`npm run build` لبناء إصدار الإنتاج.

= 11. بنية المشروع <project-layout>

```text
├── SPEC.md                     authoritative product/spec document
├── README.md                   this file
├── data/scope-data.json        starter data: products, wilayas, study cases
├── package.json                frontend scripts (dev / build / tauri)
├── scripts/
│   └── gen-pdf-fixture.mts     regenerates Rust PDF contract fixtures from TS code
├── src/                        React + TypeScript frontend
│   ├── App.tsx                 shell: top bar + sidebar + view switch
│   ├── api.ts                  IPC wrappers with browser fallbacks
│   ├── engine.ts               TS mirror of the Rust economics
│   ├── data.ts                 data schema, validation, and normalization
│   ├── pdfReport.ts            builds the PDF payload (tables + vector chart)
│   ├── useExportPdf.ts         export flow: sanitize → invoke → save dialog
│   ├── types.ts                shared serde-mirroring types
│   ├── i18n/                   en / fr / ar dictionaries + provider
│   ├── state/SimContext.tsx    global simulator state
│   ├── state/ScopeDataContext.tsx persisted editable data
│   ├── components/             TopBar, Sidebar, charts, controls, logo
│   └── views/                  simulator, optimizer, cases, editor, and analysis screens
└── src-tauri/                  Rust backend + native packaging
    ├── tauri.conf.json         window, bundle (MSI), dev/build commands
    ├── capabilities/           IPC permissions (dialog save)
    ├── assets/                 logo/ + fonts/ (embedded into the binary)
    ├── icons/                  app/installer icons
    ├── tests/fixtures/         PDF contract payloads (ar, fr)
    └── src/
        ├── main.rs             Tauri commands + plugin registration
        ├── pdf.rs              Policy Brief renderer (shaping, bidi, mirroring, layout)
        └── model/
            ├── market.rs       calibration/policy/outcome structs + simulation
            ├── scenarios.rs    four regimes + elasticity sensitivity
            ├── data.rs         reads the embedded starter dataset
            ├── optimizer.rs    wilaya LP + default wilayas from the data file
            └── presets.rs      product presets from the data file
```

= 12. استكشاف الأخطاء وإصلاحها <troubleshooting>

#table(
  columns: (2fr, 3.5fr),
  inset: 5pt,
  stroke: 0.4pt + rgb("#D5E0E5"),
  fill: (x, y) => if y == 0 { rgb("#EAF1F3") } else { white },
  [*العَرَض*], [*الحل*],
  [`cargo run` / `tauri dev`: "Port 1420 already in use"], [هناك خادم تطوير آخر يستخدم المنفذ. شغّل `cargo run --no-default-features` من مجلد `src-tauri`، أو أوقف الخادم الآخر أولًا.],
  [تنزيل PDF عند الضغط على الزر في معاينة المتصفح بدل ظهور مربع الحفظ], [هذا متوقع خارج التطبيق الأصلي؛ فمربع الحفظ متاح داخل نافذة Tauri فقط.],
  [تعديل `data/scope-data.json` لكن التطبيق يعرض الأرقام القديمة], [يضمّن البرنامج الأصلي البيانات الأولية وقت البناء؛ أعد بناء التطبيق. أما تغييرات محرر البيانات فتُحفظ في مجلد بيانات التطبيق وتُحمّل عند بدء التشغيل.],
  [وصول سعر السوق الموازية إلى 1,000,000 DZD/kg], [هذا هو الحد الوقائي العددي للنموذج، وليس توقعًا للسعر. قد يعطي التقدير قيمة عالية حتى عندما تكون الكمية المحوّلة صفرًا؛ راجع القسم 5.],
  [ظهور مربعات فارغة بدل العربية في PDF], [قد يكون الخط المضمّن لا يدعم محرفًا ما. تزيل أداة التنقية في `src/useExportPdf.ts` المحارف المعروفة؛ أضف الرموز الجديدة إلى `PDF_CHAR_FIXES` عند الحاجة.],
  [ظهور الأقواس العربية معكوسة في PDF], [ينبغي ألا يحدث ذلك الآن: تعكس `shape_text` في `src-tauri/src/pdf.rs` علامات الترقيم المتقابلة في مقاطع RTL. أضف أي أقواس جديدة إلى `mirror_char`.],
  [فشل بناء برنامج التثبيت في Windows], [تأكد من تثبيت Rust MSVC toolchain وVisual Studio Build Tools (حزمة C++) وWebView2 runtime.],
  [نافذة فارغة في وضع التطوير], [خادم الواجهة الأمامية غير مشغّل: ابدأ `npm run dev` أولًا، ثم شغّل غلاف Rust.],
)

= 13. الحصول على الشيفرة المصدرية <source-code>

لدعوة صديقك إلى GitHub:

في صفحة المستودع: Settings → Collaborators → Add people.  
أدخل اسم مستخدم GitHub أو البريد الإلكتروني، ثم أرسل الدعوة؛ وسيقبلها من بريده أو من إشعارات GitHub.

الخطوات التي ينفذها الطرف الآخر:

```bash
git clone https://github.com/USERNAME/scope-lens.git
cd scope-lens
npm install
npm run dev
```

سيتمكن من تشغيل التطبيق في المتصفح على http://localhost:1420. ولتشغيله كنافذة Windows أصلية أو بناء أداة التثبيت، سيحتاج أيضًا إلى Rust toolchain وVisual Studio Build Tools (راجع القسم 2 من README).

بعد أي تغيير: `git add .` ← `git commit -m "what changed"` ← `git push`

#align(center)[
  #text(fill: rgb("#687782"), style: "italic")[SCOPE Lens v0.1.0 — محاكاة توضيحية للنقاش حول السياسات، وليست توقعًا رسميًا.]
]
