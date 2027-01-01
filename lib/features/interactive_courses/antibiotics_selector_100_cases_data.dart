// 100 Real Evidence-Based Clinical Antibiotic Selection Cases (IDSA / Sanford / SSC 2021 / ACOG / AAP / WHO)
const List<Map<String, dynamic>> kAntibioticsSelector100Cases = [
  {
    "id": 1,
    "category": "التنفسية",
    "title": "التهاب رئوي مكتسب من المجتمع (CAP) — مريض خارجي سليم",
    "patient": "شاب 32 سنة بلا أمراض مزمنة، حمى 38.6°C، سعال بلغمي، ارتشاح فصي سفلي، CURB-65 = 0.",
    "drugs": [
      {
        "label": "Amoxicillin 1 g PO TID (أو Doxycycline)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA/ATS): الخيار الأول للمريض الخارجي السليم لتغطية المكورات الرئوية."
      },
      {
        "label": "Meropenem IV",
        "is_correct": false,
        "feedback": "مفرط الطيف جداً لمريض خارجي مستقر (يسبب مقاومة)."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يُعطى تجريبياً لـ CAP خفيف دون عوامل خطر MRSA."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي المكورات الرئوية أو الممرضات التنفسية."
      }
    ]
  },
  {
    "id": 2,
    "category": "التنفسية",
    "title": "التهاب رئوي مكتسب من المجتمع (CAP) — مريض منوّم بالجناح",
    "patient": "رجل 68 سنة مصاب بالسكري، حمى، SpO2 90%، CURB-65 = 2، نُوّم في الجناح الباطني.",
    "drugs": [
      {
        "label": "Cefazolin IV فقط",
        "is_correct": false,
        "feedback": "لا يغطي اللانمطية ولا H. influenzae بشكل كافٍ."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "يصل للبول فقط ولا يعالج الالتهاب الرئوي أبداً!"
      },
      {
        "label": "Clindamycin PO فقط",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام التنفسية ولا اللانمطية."
      },
      {
        "label": "Ceftriaxone IV + Azithromycin",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA/ATS): تغطية مثالية للمكورات الرئوية واللانمطية (Legionella/Mycoplasma)."
      }
    ]
  },
  {
    "id": 3,
    "category": "التنفسية",
    "title": "التهاب رئوي مرتبط بالتنفس الصناعي (VAP) في ICU",
    "patient": "مريض على جهاز التنفس الصناعي منذ 6 أيام، حمى 39.2°C، إفرازات قيحية، وارتشاح رئوي جديد.",
    "drugs": [
      {
        "label": "Daptomycin + Ceftriaxone",
        "is_correct": false,
        "feedback": "فخ قاتل! Daptomycin يُعطّل بسيرفاكتانت الرئة، وCeftriaxone لا يغطي Pseudomonas!"
      },
      {
        "label": "Azithromycin وحده",
        "is_correct": false,
        "feedback": "تغطية ناقصة تماماً لممرضات ICU."
      },
      {
        "label": "Vancomycin + Cefepime (أو Pip-Tazo / Meropenem)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA VAP): تغطية تجريبية مزدوجة إلزامية لـ MRSA + Pseudomonas."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد Pseudomonas وMRSA تماماً."
      }
    ]
  },
  {
    "id": 4,
    "category": "التنفسية",
    "title": "التهاب رئوي استنشاقي (Aspiration Pneumonia) مع خراج رئوي",
    "patient": "مسن مصاب بعسر بلع بعد سكتة دماغية، بلغم كريه الرائحة، وكهف رئوي في الفص السفلي الأيمن.",
    "drugs": [
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام ولا اللاهوائيات."
      },
      {
        "label": "Ampicillin-Sulbactam (أو Amoxicillin-Clavulanate)",
        "is_correct": true,
        "feedback": "صحيح 100%: يغطي المكورات واللاهوائيات الفموية بفعالية عالية."
      },
      {
        "label": "Gentamicin وحده",
        "is_correct": false,
        "feedback": "لا يغطي اللاهوائيات إطلاقاً."
      },
      {
        "label": "Aztreonam وحده",
        "is_correct": false,
        "feedback": "يغطي سالبات الغرام الهوائية فقط دون اللاهوائيات أو موجبات الغرام."
      }
    ]
  },
  {
    "id": 5,
    "category": "التنفسية",
    "title": "تفاقم حاد لمرض COPD مع بلغم قيحي متزايد",
    "patient": "رجل 65 سنة مدخن، COPD، زيادة مفاجئة في ضيق النفس وحجم وقيحية البلغم.",
    "drugs": [
      {
        "label": "Amoxicillin-Clavulanate (أو Doxycycline / Azithromycin)",
        "is_correct": true,
        "feedback": "صحيح 100% (GOLD 2024): يغطي H. influenzae وM. catarrhalis وS. pneumoniae."
      },
      {
        "label": "Linezolid IV",
        "is_correct": false,
        "feedback": "غير مستطب؛ مخصص لـ MRSA/VRE."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي ممرضات COPD."
      },
      {
        "label": "Colistin IV",
        "is_correct": false,
        "feedback": "ملاذ أخير لـ CRE/MDR فقط وذو سمية كلوية شديدة."
      }
    ]
  },
  {
    "id": 6,
    "category": "التنفسية",
    "title": "التهاب لوزتين وبلعوم عقدي مؤكد (GAS Pharyngitis)",
    "patient": "طفل 9 سنوات، حمى 39°C، إفرازات لوزية، تضخم عقد رقبية، واختبار Strep السريع موجب.",
    "drugs": [
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "ممنوع للأطفال وغير فعال ضد GAS."
      },
      {
        "label": "TMP-SMX PO",
        "is_correct": false,
        "feedback": "لا يقضي على المكورات العقدية A ولا يمنع الحمى الروماتيزمية!"
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال ضد GAS."
      },
      {
        "label": "Penicillin V أو Amoxicillin PO لـ 10 أيام",
        "is_correct": true,
        "feedback": "صحيح 100%: المكورات العقدية A لا تزال حساسة 100% للبنسلين وتمنع الحمى الروماتيزمية."
      }
    ]
  },
  {
    "id": 7,
    "category": "التنفسية",
    "title": "التهاب رئوي لانمطي بـ Legionella pneumophila",
    "patient": "رجل 56 سنة، حمى عالية مع بطء قلب نسبي، إسهال، ونقص صوديوم Na 126، ومستضد Legionella البولي موجب.",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي Legionella إطلاقاً."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد البكتيريا اللانمطية."
      },
      {
        "label": "Azithromycin أو Levofloxacin",
        "is_correct": true,
        "feedback": "صحيح 100%: الماكروليدات والفلوروكينولونات التنفسية هي العلاج النوعي لـ Legionella."
      },
      {
        "label": "Ceftriaxone وحده",
        "is_correct": false,
        "feedback": "البيتالاكتام غير فعالة ضد Legionella (بكتيريا داخل خلوية بلا جدار تقليدي)."
      }
    ]
  },
  {
    "id": 8,
    "category": "التنفسية",
    "title": "السعال الديكي المؤكد (Pertussis — Bordetella pertussis)",
    "patient": "رضيع 5 أشهر بنوبات سعال متلاحقة تنتهي بشهقة (Whoop) وقيء بعد السعال.",
    "drugs": [
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد Pertussis."
      },
      {
        "label": "Azithromycin PO لـ 5 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC/AAP): الماكروليد هو الخيار الأول للعلاج وتقليل العدوى."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد Bordetella pertussis."
      },
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "ليس الخيار الأول للرضّع."
      }
    ]
  },
  {
    "id": 9,
    "category": "التنفسية",
    "title": "التهاب جيوب أنفية جرثومي حاد مستمر > 10 أيام",
    "patient": "بالغ 40 سنة، ألم وجهي، إفرازات أنفية قيحية وحمى مستمرة لـ 12 يوماً دون تحسن.",
    "drugs": [
      {
        "label": "Amoxicillin-Clavulanate PO لـ 5–7 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): الخيار الأول لتغطية S. pneumoniae وH. influenzae المنتجة لبيتالاكتاماز."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "مقاومة عالية جداً للمكورات الرئوية (> 40%) فلا يُنصح به للجيوب!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير مستطب إطلاقاً."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      }
    ]
  },
  {
    "id": 10,
    "category": "التنفسية",
    "title": "التهاب رئوي حاد في ICU مع اشتباه MRSA (ما بعد الإنفلونزا)",
    "patient": "شاب 38 سنة تدهور سريعاً بعد إنفلونزا حادة بارتشاح رئوي نخرِي وصدمة.",
    "drugs": [
      {
        "label": "Daptomycin + Ceftriaxone",
        "is_correct": false,
        "feedback": "Daptomycin يُعطّل بسيرفاكتانت الرئة وممنوع في الالتهاب الرئوي!"
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال تماماً."
      },
      {
        "label": "Ciprofloxacin وحده",
        "is_correct": false,
        "feedback": "لا يغطي MRSA."
      },
      {
        "label": "Vancomycin (أو Linezolid) + Ceftriaxone + Azithromycin",
        "is_correct": true,
        "feedback": "صحيح 100%: MRSA النخري شائع بعد الإنفلونزا ويجب تغطيته فوراً (Linezolid يثبط السموم أيضاً)."
      }
    ]
  },
  {
    "id": 11,
    "category": "المسالك البولية",
    "title": "التهاب مثانة بسيط غير معقد لدى شابة غير حامل",
    "patient": "سيدة 25 سنة، حرقة وتكرار بول لـ 3 أيام، بلا حمى ولا ألم خاصرة، غير حامل.",
    "drugs": [
      {
        "label": "Meropenem IV",
        "is_correct": false,
        "feedback": "إسراف مفرط لمضاد ملاذ أخير!"
      },
      {
        "label": "Amoxicillin وحده",
        "is_correct": false,
        "feedback": "نسبة مقاومة E. coli عالية جداً (> 50%)."
      },
      {
        "label": "Nitrofurantoin 100 mg PO BID لـ 5 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): الخيار الأول الفعال والآمن مع أقل مقاومة بكتيرية."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "يجب تجنب الفلوروكينولونات كخط أول في التهاب المثانة البسيط (تحذير FDA)."
      }
    ]
  },
  {
    "id": 12,
    "category": "المسالك البولية",
    "title": "التهاب حويضة وكلية حاد (Acute Pyelonephritis) — مريضة منوّمة",
    "patient": "سيدة 42 سنة، حمى 39.4°C، رعشة، قيء، ألم خاصرة يمنى شديد، وWBC 17,000.",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي E. coli سالبة الغرام."
      },
      {
        "label": "Ceftriaxone 1–2 g IV يومياً",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): تغطية ممتازة لأنسجة الكلية ومجرى الدم بجرعة مريحة."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "ممنوع في التهاب الكلية لأنه لا يصل لأنسجة الكلية ولا الدم!"
      },
      {
        "label": "Fosfomycin PO",
        "is_correct": false,
        "feedback": "للمثانة السفلية فقط ولا يعالج التهاب الكلية."
      }
    ]
  },
  {
    "id": 13,
    "category": "المسالك البولية",
    "title": "بيلة جرثومية لا عرضية / التهاب مثانة لدى حامل في الشهر الخامس",
    "patient": "حامل 22 أسبوعاً، مزرعة بول موجبة لـ E. coli (> 100,000 CFU) مع حرقة بول.",
    "drugs": [
      {
        "label": "Cefalexin أو Amoxicillin-Clavulanate (أو Nitrofurantoin بالثلث الثاني)",
        "is_correct": true,
        "feedback": "صحيح 100% (ACOG): آمن تماماً للجنين وفعال لمنع التهاب الكلية والولادة المبكرة."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "محظور في الحمل (أذية غضاريف الجنين)."
      },
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "محظور في الحمل (تصبغ الأسنان وتثبيط العظام)."
      },
      {
        "label": "TMP-SMX PO",
        "is_correct": false,
        "feedback": "يُتجنب في الثلث الأول والأخير من الحمل."
      }
    ]
  },
  {
    "id": 14,
    "category": "المسالك البولية",
    "title": "التهاب مسالك بولية معقد ببكتيريا E. coli منتجة لـ ESBL",
    "patient": "رجل 70 سنة بحمى وتجرثم دم بولي، أظهرت المزرعة E. coli مقاومة لجميع السيفالوسبورينات (ESBL+).",
    "drugs": [
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "مقاوم تماماً لإنزيمات ESBL."
      },
      {
        "label": "Cefepime IV",
        "is_correct": false,
        "feedback": "أقل فعالية من الكاربابينيمات في تجرثم دم ESBL."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "مقاوم تماماً."
      },
      {
        "label": "Meropenem أو Ertapenem IV",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA AMR): الكاربابينيمات هي العلاج الذهبي لعدوى ESBL الجهازية."
      }
    ]
  },
  {
    "id": 15,
    "category": "المسالك البولية",
    "title": "التهاب بروستات جرثومي حاد (Acute Bacterial Prostatitis)",
    "patient": "رجل 52 سنة، حمى 39°C، عسر بول، ألم عجاني، وبروستات مؤلمة ومنتفخة.",
    "drugs": [
      {
        "label": "Fosfomycin وحده",
        "is_correct": false,
        "feedback": "ليس الخيار القياسي لالتهاب البروستات الحاد مع حمى."
      },
      {
        "label": "Clindamycin PO",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام المعوية."
      },
      {
        "label": "Ciprofloxacin أو Levofloxacin (أو Ceftriaxone IV أولاً)",
        "is_correct": true,
        "feedback": "صحيح 100%: الفلوروكينولونات وTMP-SMX تخترق نسيج البروستات بأعلى تركيز."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "لا يخترق نسيج البروستات إطلاقاً."
      }
    ]
  },
  {
    "id": 16,
    "category": "المسالك البولية",
    "title": "التهاب مسالك بولية مرتبط بالقسطرة (CAUTI) مع حمى",
    "patient": "مريض منوّم بقسطرة فولي منذ 10 أيام، حمى 38.9°C وألم فوق العانة.",
    "drugs": [
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد سالبات الغرام البولية."
      },
      {
        "label": "تغيير/إزالة القسطرة + Cefepime أو Pip-Tazo IV",
        "is_correct": true,
        "feedback": "صحيح 100%: إزالة القسطرة (Biofilm) أساسية مع تغطية Pseudomonas وممرضات المستشفى."
      },
      {
        "label": "Nitrofurantoin مع إبقاء القسطرة",
        "is_correct": false,
        "feedback": "غير كافٍ لعدوى جهازية وحمى."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي ممرضات المسالك البولية."
      }
    ]
  },
  {
    "id": 17,
    "category": "المسالك البولية",
    "title": "التهاب مثانة بسيط بجرعة واحدة لمريضة تفضل جرعة وحيدة",
    "patient": "شابة 30 سنة، التهاب مثانة غير معقد، حساسية من Nitrofurantoin.",
    "drugs": [
      {
        "label": "Fosfomycin 3 g PO جرعة واحدة",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): جرعة وحيدة عالية الفعالية ومعتمدة كخط أول للمثانة."
      },
      {
        "label": "Vancomycin PO",
        "is_correct": false,
        "feedback": "لا يُمتص من الأمعاء ولا يصل للبول إطلاقاً!"
      },
      {
        "label": "Linezolid PO",
        "is_correct": false,
        "feedback": "غير فعال ضد E. coli."
      },
      {
        "label": "Clindamycin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد سالبات الغرام."
      }
    ]
  },
  {
    "id": 18,
    "category": "المسالك البولية",
    "title": "التهاب مسالك بولية ببكتيريا Enterococcus faecalis حساسة للأمبيسيلين",
    "patient": "مريضة مسنة، مزرعة بول موجبة لـ Enterococcus faecalis حساسة لـ Ampicillin.",
    "drugs": [
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "فخ شهير! جميع السيفالوسبورينات مقاومة طبيعياً لـ Enterococcus!"
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "السيفالوسبورينات لا تغطي Enterococcus إطلاقاً."
      },
      {
        "label": "TMP-SMX PO",
        "is_correct": false,
        "feedback": "غير فعال سريرياً ضد Enterococcus."
      },
      {
        "label": "Amoxicillin أو Ampicillin",
        "is_correct": true,
        "feedback": "صحيح 100%: الخيار الذهبي لـ E. faecalis الحساسة."
      }
    ]
  },
  {
    "id": 19,
    "category": "المسالك البولية",
    "title": "التهاب حويضة وكلية لدى مريض فشل كلوي (CrCl = 20 mL/min)",
    "patient": "رجل 68 سنة بفشل كلوي مزمن، حمى وألم خاصرة، E. coli حساسة لـ Ceftriaxone.",
    "drugs": [
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "ممنوع تماماً عند CrCl < 30 mL/min!"
      },
      {
        "label": "Colistin IV",
        "is_correct": false,
        "feedback": "سمية كلوية عالية جداً وغير مبرر."
      },
      {
        "label": "Ceftriaxone IV (بلا حاجة لتعديل كلوي)",
        "is_correct": true,
        "feedback": "صحيح 100%: آمن جداً في القصور الكلوي لإطراحه المزدوج الكبدي والكلوي."
      },
      {
        "label": "Gentamicin IV",
        "is_correct": false,
        "feedback": "سمية كلوية شديدة جداً في مريض فشل كلوي!"
      }
    ]
  },
  {
    "id": 20,
    "category": "المسالك البولية",
    "title": "التهاب مسالك بولية ببكتيريا CRE (مقاومة للكاربابينيمات)",
    "patient": "مريض ICU، مزرعة بول ودم: Klebsiella pneumoniae منتجة لـ KPC (مقاومة لـ Meropenem).",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام."
      },
      {
        "label": "Ceftazidime-Avibactam (أو Meropenem-Vaborbactam)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA AMR): الخط الأول الحديث والآمن لعدوى KPC-CRE."
      },
      {
        "label": "Meropenem وحده",
        "is_correct": false,
        "feedback": "مقاوم لإنزيم KPC."
      },
      {
        "label": "Cefazolin IV",
        "is_correct": false,
        "feedback": "مقاوم تماماً."
      }
    ]
  },
  {
    "id": 21,
    "category": "الجلد والعظام",
    "title": "التهاب نسيج خلوي غير قيحي (Non-Purulent Cellulitis) في الساق",
    "patient": "رجل 50 سنة، احمرار دافئ ومؤلم في الساق دون خراج أو قيح، مستقر.",
    "drugs": [
      {
        "label": "Cefalexin PO (أو Cefazolin IV إذا منوّم)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA SSTI): المسبب الرئيسي هو المكورات العقدية (Strep) وMSSA."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي المكورات العقدية أو العنقودية."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "تغطية ضعيفة لموجبات الغرام الجلدية."
      },
      {
        "label": "Aztreonam IV",
        "is_correct": false,
        "feedback": "لا يغطي موجبات الغرام إطلاقاً."
      }
    ]
  },
  {
    "id": 22,
    "category": "الجلد والعظام",
    "title": "خراج جلدي قيحي (Purulent Abscess) مع اشتباه MRSA",
    "patient": "شاب 26 سنة، خراج مؤلم ومتقيح في الساعد بقطر 4 سم مع احمرار محيط.",
    "drugs": [
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "السيفالوسبورينات لا تغطي MRSA!"
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "مقاوم لـ MRSA."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "مقاومة عالية جداً لـ MRSA."
      },
      {
        "label": "شق وتصريف (I&D) + TMP-SMX أو Doxycycline PO",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): التصريف الجراحي هو الأساس مع تغطية فموية لـ CA-MRSA."
      }
    ]
  },
  {
    "id": 23,
    "category": "الجلد والعظام",
    "title": "التهاب اللفافة الناخر (Necrotizing Fasciitis — طارئ جراحي قاتل)",
    "patient": "مريض سكري بألم ساق مبرح يفوق شكل الجلد، فقاعات دموية، فرقعات تحت الجلد، وصدمة.",
    "drugs": [
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "غير كافٍ تماماً."
      },
      {
        "label": "Gentamicin وحده",
        "is_correct": false,
        "feedback": "لا يغطي المكورات ولا اللاهوائيات."
      },
      {
        "label": "تنظيف جراحي فوري + Vancomycin + Pip-Tazo/Meropenem + Clindamycin",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): تغطية شاملة + Clindamycin لوقف إنتاج السموم البكتيرية!"
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "إهمال قاتل لعدوى نخرية سريعة الانتشار!"
      }
    ]
  },
  {
    "id": 24,
    "category": "الجلد والعظام",
    "title": "قدم سكري مصابة بعدوى متوسطة-شديدة مع رائحة كريهة",
    "patient": "مريض سكري 62 سنة، قرحة قدم عميقة قيحية كريهة الرائحة مع احمرار > 2 سم.",
    "drugs": [
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال لعدوى القدم السكري."
      },
      {
        "label": "Piperacillin-Tazobactam (+ Vancomycin إذا خطر MRSA)",
        "is_correct": true,
        "feedback": "صحيح 100%: عدوى متعددة الميكروبات (موجبة + سالبة + لاهوائيات + Pseudomonas)."
      },
      {
        "label": "Cefazolin وحده",
        "is_correct": false,
        "feedback": "لا يغطي اللاهوائيات ولا Pseudomonas."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      }
    ]
  },
  {
    "id": 25,
    "category": "الجلد والعظام",
    "title": "عضة كلب أو قطة عميقة في اليد (Animal Bite)",
    "patient": "شاب 29 سنة تعرض لعضة قطة عميقة في اليد قبل 6 ساعات (احتمال Pasteurella multocida).",
    "drugs": [
      {
        "label": "Amoxicillin-Clavulanate PO لـ 5–7 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): الخيار الذهبي لتغطية Pasteurella والمكورات واللاهوائيات الفموية."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "فخ شهير! Cefalexin لا يغطي Pasteurella multocida ولا اللاهوائيات!"
      },
      {
        "label": "Clindamycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي Pasteurella multocida."
      },
      {
        "label": "Erythromycin PO",
        "is_correct": false,
        "feedback": "فعالية ضعيفة جداً ضد Pasteurella."
      }
    ]
  },
  {
    "id": 26,
    "category": "الجلد والعظام",
    "title": "التهاب عظم ونقي حاد (Acute Osteomyelitis) — علاج تجريبي",
    "patient": "رجل 55 سنة بحمى وألم عظمي عميق وMRI يؤكد التهاب عظم ونقي.",
    "drugs": [
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "لا يصل للعظم أبداً."
      },
      {
        "label": "Metronidazole وحده",
        "is_correct": false,
        "feedback": "لا يغطي Staph aureus (المسبب الأول)."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال لالتهاب العظم."
      },
      {
        "label": "Vancomycin + Ceftriaxone (أو Cefepime)",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية تجريبية لـ MRSA والعصيات سالبة الغرام حتى نتيجة خزعة العظم."
      }
    ]
  },
  {
    "id": 27,
    "category": "الجلد والعظام",
    "title": "التهاب مفصل إنتاني حاد (Septic Arthritis) في الركبة",
    "patient": "رجل 45 سنة، ركبة متورمة ساخنة مؤلمة بشدة، بزل المفصل: WBC 85,000.",
    "drugs": [
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "ليس علاجاً تجريبياً أولياً."
      },
      {
        "label": "Ciprofloxacin PO وحده",
        "is_correct": false,
        "feedback": "لا يغطي MRSA."
      },
      {
        "label": "تصريف المفصل + Vancomycin + Ceftriaxone IV",
        "is_correct": true,
        "feedback": "صحيح 100%: يغطي MRSA والمكورات البنية وسالبات الغرام حتى نتيجة المزرعة."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير كافٍ لطارئ مفصلي."
      }
    ]
  },
  {
    "id": 28,
    "category": "الجلد والعظام",
    "title": "القوباء الموضعية البسيطة (Localized Impetigo) لدى طفل",
    "patient": "طفل 6 سنوات، قشور عسلية اللون محدودة حول الفم والأنف دون حمى.",
    "drugs": [
      {
        "label": "Metronidazole جل",
        "is_correct": false,
        "feedback": "لا يغطي Staph/Strep."
      },
      {
        "label": "Mupirocin 2% مرهم موضعي TID لـ 5 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): العلاج الموضعي كافٍ وفعال للقوباء المحدودة."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "مبالغة شديدة لعدوى سطحية بسيطة."
      },
      {
        "label": "Meropenem IV",
        "is_correct": false,
        "feedback": "غير مبرر إطلاقاً."
      }
    ]
  },
  {
    "id": 29,
    "category": "الجلد والعظام",
    "title": "الحمرة الجلدية الكلاسيكية (Erysipelas) في الوجه",
    "patient": "سيدة 58 سنة، احمرار سطحي لامع حاد الحواف ومرتفع قليلاً في الخد مع حمى.",
    "drugs": [
      {
        "label": "Penicillin أو Cefalexin (أو Ceftriaxone IV)",
        "is_correct": true,
        "feedback": "صحيح 100%: المسبب شبه الحصري هو المكورات العقدية (Streptococcus pyogenes)."
      },
      {
        "label": "Gentamicin IV",
        "is_correct": false,
        "feedback": "لا يغطي المكورات العقدية."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال ضد العقديات."
      },
      {
        "label": "Aztreonam IV",
        "is_correct": false,
        "feedback": "لا يغطي موجبات الغرام."
      }
    ]
  },
  {
    "id": 30,
    "category": "الجلد والعظام",
    "title": "عدوى جرح حرق واسع بإفرازات خضراء (Pseudomonas aeruginosa)",
    "patient": "مريض حرق 30% في اليوم السابع، إفرازات خضراء مزرقة برائحة حلوة وحمى.",
    "drugs": [
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "فخ شهير! Ceftriaxone لا يغطي Pseudomonas!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "يغطي موجبات الغرام فقط."
      },
      {
        "label": "Cefazolin IV",
        "is_correct": false,
        "feedback": "لا يغطي Pseudomonas."
      },
      {
        "label": "Cefepime أو Piperacillin-Tazobactam أو Meropenem IV",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية قوية ضد Pseudomonas aeruginosa."
      }
    ]
  },
  {
    "id": 31,
    "category": "الجهاز العصبي",
    "title": "التهاب سحايا جرثومي حاد — بالغ 30 سنة (18–50 سنة)",
    "patient": "شاب 30 سنة، حمى 39.8°C، تيبس رقبة، صداع شديد، ورهاب ضوء.",
    "drugs": [
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "فموي وغير كافٍ لطارئ سحائي قاتل."
      },
      {
        "label": "Gentamicin IV وحده",
        "is_correct": false,
        "feedback": "عبور ضعيف جداً لـ BBB ولا يغطي المكورات الرئوية."
      },
      {
        "label": "Vancomycin + Ceftriaxone 2 g IV Q12H + Dexamethasone",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): يغطي S. pneumoniae المقاومة وN. meningitidis، والديكساميثازون قبل/مع الجرعة الأولى."
      },
      {
        "label": "Cefazolin IV",
        "is_correct": false,
        "feedback": "لا يعبر الحاجز الدموي الدماغي (BBB) إطلاقاً!"
      }
    ]
  },
  {
    "id": 32,
    "category": "الجهاز العصبي",
    "title": "التهاب سحايا جرثومي حاد — مسن 68 سنة (> 50 سنة)",
    "patient": "رجل 68 سنة، حمى وتخليط ذهني وتيبس رقبة، بزل قطني قيحي.",
    "drugs": [
      {
        "label": "Clindamycin IV",
        "is_correct": false,
        "feedback": "لا يعبر السائل الدماغي الشوكي جيداً."
      },
      {
        "label": "Vancomycin + Ceftriaxone + Ampicillin IV (+ Dexamethasone)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): إضافة **Ampicillin** إلزامية لمن هم > 50 سنة لتغطية *Listeria monocytogenes*!"
      },
      {
        "label": "Vancomycin + Ceftriaxone فقط",
        "is_correct": false,
        "feedback": "ناقص! السيفالوسبورينات لا تغطي *Listeria* إطلاقاً!"
      },
      {
        "label": "Ciprofloxacin IV",
        "is_correct": false,
        "feedback": "غير معتمد كعلاج أولي لالتهاب السحايا."
      }
    ]
  },
  {
    "id": 33,
    "category": "الجهاز العصبي",
    "title": "التهاب سحايا بعد جراحة أعصاب / تحويلة بطينية (Post-Neurosurgery)",
    "patient": "مريض بعد عملية دماغية ووجود تحويلة VP Shunt، حمى وتدهور وعي.",
    "drugs": [
      {
        "label": "Vancomycin + Cefepime (أو Meropenem) IV",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية MRSA + *Pseudomonas aeruginosa* وStaph epidermidis."
      },
      {
        "label": "Ceftriaxone وحده",
        "is_correct": false,
        "feedback": "لا يغطي MRSA ولا Pseudomonas."
      },
      {
        "label": "Ampicillin وحده",
        "is_correct": false,
        "feedback": "تغطية ناقصة تماماً."
      },
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "غير مناسب لالتهاب السحايا القيحي."
      }
    ]
  },
  {
    "id": 34,
    "category": "الجهاز العصبي",
    "title": "خراج دماغي جرثومي (Brain Abscess) غير ما بعد الجراحة",
    "patient": "رجل 45 سنة بالتهاب جيوب مزمن، صداع بؤري، وحمى، وMRI يظهر خراجاً دماغياً.",
    "drugs": [
      {
        "label": "Cefazolin + Gentamicin",
        "is_correct": false,
        "feedback": "لا يعبران الحاجز الدماغي الدماغي جيداً."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "عبور ضعيف جداً للدماغ."
      },
      {
        "label": "Ceftriaxone + Metronidazole (+ Vancomycin إذا اشتباه MRSA)",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية العقديات واللاهوائيات بعبور ممتاز لنسيج الدماغ."
      }
    ]
  },
  {
    "id": 35,
    "category": "الجهاز العصبي",
    "title": "التهاب سحايا وليدي (Neonatal Meningitis — عمر 10 أيام)",
    "patient": "وليد عمره 10 أيام، حمى، خمول، ورفض رضاعة (خطر GBS وE. coli وListeria).",
    "drugs": [
      {
        "label": "Ciprofloxacin IV",
        "is_correct": false,
        "feedback": "محظور كخط أول لحديثي الولادة."
      },
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي E. coli."
      },
      {
        "label": "Ampicillin + Cefotaxime (أو Gentamicin) IV",
        "is_correct": true,
        "feedback": "صحيح 100% (AAP): Ampicillin لـ Listeria/GBS + Cefotaxime لـ E. coli؛ يُمنع Ceftriaxone للوليد (< 28 يوماً) لخطر اليرقان النووي!"
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "محظور لحديثي الولادة (< 28 يوماً) لأنه يزيح البيليروبين ويسبب Kernicterus!"
      }
    ]
  },
  {
    "id": 36,
    "category": "الجهاز العصبي",
    "title": "الزهري العصبي (Neurosyphilis)",
    "patient": "رجل 48 سنة باضطراب مشية وضعف رؤية وVDRL موجب في السائل الدماغي الشوكي.",
    "drugs": [
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد الزهري العصبي."
      },
      {
        "label": "Aqueous Crystalline Penicillin G IV لـ 10–14 يوماً",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): العلاج الوحيد المعتمد بتركيز قاتل للولبيات في CSF."
      },
      {
        "label": "Benzathine Penicillin IM",
        "is_correct": false,
        "feedback": "لا يعبر السائل الدماغي الشوكي بتركيز علاجي!"
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "مقاومة عالية ولا يعبر CSF."
      }
    ]
  },
  {
    "id": 37,
    "category": "الجهاز العصبي",
    "title": "داء لايم العصبي (Lyme Neuroborreliosis — التهاب سحايا/شلل عصب وجهي)",
    "patient": "مريض بعد لدغة قرادة، شلل عصب وجهي ثنائي وتهاب سحايا لمفاوي واختبار Lyme موجب.",
    "drugs": [
      {
        "label": "Ceftriaxone IV (أو Doxycycline PO)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): عبور ممتاز للـ CNS وفعالية عالية ضد Borrelia burgdorferi."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال ضد Borrelia."
      },
      {
        "label": "Gentamicin IV",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 38,
    "category": "الجهاز العصبي",
    "title": "الوقاية للمخالطين المقربين لحالة التهاب سحايا بالمكورات السحائية (Meningococcal Prophylaxis)",
    "patient": "أفراد أسرة مريض شُخّص بالتهاب سحايا بـ Neisseria meningitidis.",
    "drugs": [
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "لا يقضي على الاستعمار البلعومي للمكورات السحائية."
      },
      {
        "label": "Vancomycin PO",
        "is_correct": false,
        "feedback": "لا يُمتص ولا يغطي Neisseria."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Rifampin PO (أو Ciprofloxacin جرعة واحدة / Ceftriaxone IM للحامل)",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): يقضي على الاستعمار البلعومي ويمنع العدوى الثانوية."
      }
    ]
  },
  {
    "id": 39,
    "category": "الجهاز العصبي",
    "title": "التهاب سحايا في مريض لديه حساسية تأقية شديدة من البنسلين",
    "patient": "بالغ 40 سنة بالتهاب سحايا جرثومي، لديه تاريخ Anaphylaxis من البنسلين.",
    "drugs": [
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "فموي ولا يعبر CSF."
      },
      {
        "label": "Clindamycin IV",
        "is_correct": false,
        "feedback": "لا يعبر CSF."
      },
      {
        "label": "Vancomycin + Moxifloxacin (أو Aztreonam + Vancomycin؛ وMeropenem آمن غالباً)",
        "is_correct": true,
        "feedback": "صحيح 100%: بديل آمن يغطي المكورات الرئوية وسالبات الغرام بعبور ممتاز لـ CSF."
      },
      {
        "label": "Ampicillin IV",
        "is_correct": false,
        "feedback": "خطر صدمة تأقية قاتلة."
      }
    ]
  },
  {
    "id": 40,
    "category": "الجهاز العصبي",
    "title": "خراج فوق الجافية الشوكي (Spinal Epidural Abscess)",
    "patient": "مريض بألم ظهر شديد، حمى، وضعف تدريجي في الساقين، وMRI يؤكد خراجاً فوق الجافية.",
    "drugs": [
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      },
      {
        "label": "تخفيف ضغط جراحي + Vancomycin + Cefepime (أو Ceftriaxone)",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية MRSA وسالبات الغرام مع تدخل جراحي عاجل لمنع الشلل الدائم."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير كافٍ تماماً."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 41,
    "category": "الإنتان والدم",
    "title": "صدمة إنتانية غير معروفة المصدر (Septic Shock — حزمة الساعة الأولى)",
    "patient": "مريض 64 سنة، حرارة 39.5°C، ضغط 76/44 (MAP 55)، لاكتات 5.2، منوّم منذ 5 أيام.",
    "drugs": [
      {
        "label": "Vancomycin + Piperacillin-Tazobactam (أو Cefepime / Meropenem) خلال ≤ 1 ساعة",
        "is_correct": true,
        "feedback": "صحيح 100% (SSC 2021): تغطية واسعة فورية لـ MRSA + Pseudomonas خلال أول ساعة!"
      },
      {
        "label": "انتظار نتيجة المزرعة 48 ساعة",
        "is_correct": false,
        "feedback": "خطأ قاتل! كل ساعة تأخير ترفع الوفيات بـ 7–8%!"
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال ولا يُعطى فموياً في الصدمة."
      },
      {
        "label": "Cefazolin وحده",
        "is_correct": false,
        "feedback": "تغطية ضيقة جداً لصدمة إنتانية مكتسبة من المستشفى."
      }
    ]
  },
  {
    "id": 42,
    "category": "الإنتان والدم",
    "title": "تجرثم دم مؤكد بـ MSSA (عنقودية حساسة للميثيسيلين)",
    "patient": "مريض 50 سنة، مزرعتا دم موجبتان لـ MSSA (حساسة لـ Oxacillin وCefazolin).",
    "drugs": [
      {
        "label": "الاستمرار على Vancomycin IV",
        "is_correct": false,
        "feedback": "أقل فعالية وأعلى وفيات وسمية كلوية في MSSA!"
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "مقاومة سريعة وغير معتمد."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "مثبط وغير فعال لتجرثم الدم."
      },
      {
        "label": "Cefazolin IV (أو Oxacillin / Nafcillin IV)",
        "is_correct": true,
        "feedback": "صحيح 100%: البيتالاكتام ضد العنقوديات أسرع قتلاً وأقل وفيات من Vancomycin في MSSA!"
      }
    ]
  },
  {
    "id": 43,
    "category": "الإنتان والدم",
    "title": "تجرثم دم مؤكد بـ MRSA مع صدمة وسمية كلوية بـ Vancomycin",
    "patient": "مريض تجرثم دم بـ MRSA، ارتفع الكرياتينين بشدة مع Vancomycin (دون التهاب رئوي).",
    "drugs": [
      {
        "label": "Linezolid PO",
        "is_correct": false,
        "feedback": "مثبط للبكتيريا وليس الخيار الأول في تجرثم الدم غير الرئوي."
      },
      {
        "label": "Cefazolin IV",
        "is_correct": false,
        "feedback": "لا يغطي MRSA."
      },
      {
        "label": "Daptomycin 8–10 mg/kg IV يومياً",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): مبيد قوي لـ MRSA في الدم والشغاف وآمن كلوياً (راقب CPK أسبوعياً)."
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "مقاوم لـ MRSA."
      }
    ]
  },
  {
    "id": 44,
    "category": "الإنتان والدم",
    "title": "الحمى العدلية (Febrile Neutropenia — ANC < 500 بعد الكيماوي)",
    "patient": "مريض سرطان دم بعد الكيماوي، ANC = 120، حرارة مفاجئة 38.7°C، مستقر حالياً.",
    "drugs": [
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "خطأ قاتل في الحمى العدلية."
      },
      {
        "label": "Cefepime أو Piperacillin-Tazobactam أو Meropenem IV خلال ≤ 1 ساعة",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA FN): تغطية فورية لـ *Pseudomonas*؛ ولا نضيف Vancomycin إلا عند استطباب محدد (صدمة/قسطرة/التهاب جلد)."
      },
      {
        "label": "Amoxicillin-Clavulanate PO فقط",
        "is_correct": false,
        "feedback": "غير كافٍ لـ High-Risk Febrile Neutropenia."
      },
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي *Pseudomonas* القاتلة في مرضى نقص العدلات!"
      }
    ]
  },
  {
    "id": 45,
    "category": "الإنتان والدم",
    "title": "إنتان خاطف في مريض مستأصل الطحال (OPSI — Asplenia)",
    "patient": "رجل 36 سنة مستأصل الطحال سابقاً، حمى 39.8°C، رعشة، طفح فرفري، وهبوط ضغط.",
    "drugs": [
      {
        "label": "Ceftriaxone 2 g IV + Vancomycin IV فوراً",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية فورية للبكتيريا المحفظة (S. pneumoniae, N. meningitidis, H. influenzae)."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير كافٍ لصدمة إنتانية خاطفة."
      },
      {
        "label": "Gentamicin وحده",
        "is_correct": false,
        "feedback": "لا يغطي المكورات الرئوية."
      },
      {
        "label": "Metronidazole IV",
        "is_correct": false,
        "feedback": "لا يغطي البكتيريا المحفظة."
      }
    ]
  },
  {
    "id": 46,
    "category": "الإنتان والدم",
    "title": "التهاب شغاف قلب صمام طبيعي (Native Valve Endocarditis — علاج تجريبي)",
    "patient": "رجل 45 سنة بحمى مستمرة، نفخة قلبية جديدة، وتنبتات على الصمام التاجي بالإيكو.",
    "drugs": [
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "مثبط وغير فعال لالتهاب الشغاف."
      },
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "غير مبيد للبكتيريا."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      },
      {
        "label": "Vancomycin + Ceftriaxone IV (بعد سحب 3 مزارع دم)",
        "is_correct": true,
        "feedback": "صحيح 100% (AHA/IDSA): يغطي Staph (بما فيها MRSA) وStrep وEnterococcus وHACEK."
      }
    ]
  },
  {
    "id": 47,
    "category": "الإنتان والدم",
    "title": "التهاب شغاف صمام صناعي (Prosthetic Valve Endocarditis — MRSA/Staph)",
    "patient": "مريض بصمام أبهري صناعي، مزرعة الدم موجبة لـ MRSA.",
    "drugs": [
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال تماماً."
      },
      {
        "label": "Vancomycin وحده لأسبوع",
        "is_correct": false,
        "feedback": "غير كافٍ لصمام صناعي (يحتاج ≥ 6 أسابيع مع Rifampin/Gentamicin)."
      },
      {
        "label": "Vancomycin + Gentamicin + Rifampin IV",
        "is_correct": true,
        "feedback": "صحيح 100% (AHA): إضافة **Rifampin** ضرورية لاختراق الـ Biofilm على الصمام الصناعي!"
      },
      {
        "label": "Cefazolin وحده",
        "is_correct": false,
        "feedback": "لا يغطي MRSA ولا Biofilm."
      }
    ]
  },
  {
    "id": 48,
    "category": "الإنتان والدم",
    "title": "عدوى مجرى الدم المرتبطة بالقسطرة المركزية (CLABSI)",
    "patient": "مريض ICU بقسطرة CVC، حمى ورعشة، ومزارع دم متزامنة تؤكد CLABSI.",
    "drugs": [
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "غير مناسب."
      },
      {
        "label": "إزالة القسطرة + Vancomycin + Cefepime (أو Pip-Tazo)",
        "is_correct": true,
        "feedback": "صحيح 100%: إزالة مصدر العدوى مع تغطية Staph/MRSA وسالبات الغرام."
      },
      {
        "label": "إبقاء القسطرة مع Cefalexin PO",
        "is_correct": false,
        "feedback": "فشل علاجي مؤكد وخطر صدمة إنتانية."
      },
      {
        "label": "Metronidazole IV",
        "is_correct": false,
        "feedback": "لا يغطي ممرضات القساطر."
      }
    ]
  },
  {
    "id": 49,
    "category": "الإنتان والدم",
    "title": "التهاب شغاف بكتيري بـ Streptococcus viridans حساس جداً للبنسلين",
    "patient": "رجل 52 سنة، مزرعة الدم: S. viridans (MIC ≤ 0.12) على صمام طبيعي.",
    "drugs": [
      {
        "label": "Penicillin G أو Ceftriaxone IV لـ 4 أسابيع",
        "is_correct": true,
        "feedback": "صحيح 100% (AHA): علاج مبيد وفعال جداً مع أقل سمية."
      },
      {
        "label": "Linezolid PO",
        "is_correct": false,
        "feedback": "مثبط ولا يُستخدم كخط أول."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "فعالية ضعيفة ضد العقديات."
      },
      {
        "label": "Aztreonam IV",
        "is_correct": false,
        "feedback": "لا يغطي موجبات الغرام."
      }
    ]
  },
  {
    "id": 50,
    "category": "الإنتان والدم",
    "title": "عدوى دموية ببكتيريا VRE (مكورات معوية مقاومة للفانكومايسين)",
    "patient": "مريض ICU، مزرعة دم موجبة لـ Vancomycin-Resistant Enterococcus faecium.",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "مقاومة مؤكدة (VRE)!"
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "مقاومة طبيعية لـ Enterococcus."
      },
      {
        "label": "Meropenem IV",
        "is_correct": false,
        "feedback": "غير فعال ضد E. faecium."
      },
      {
        "label": "Daptomycin (جرعة عالية 10–12 mg/kg) أو Linezolid IV",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): الخياران المعتمدان لتجرثم الدم بـ VRE."
      }
    ]
  },
  {
    "id": 51,
    "category": "البطن والجهاز الهضمي",
    "title": "التهاب زائدة دودية مثقوب / التهاب صفاق مجتمعي",
    "patient": "شاب 24 سنة، ألم بطني معمّم، بطن خشبي، وحمى؛ تشخيص التهاب زائدة مثقوب.",
    "drugs": [
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام ولا اللاهوائيات."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير مناسب لالتهاب الصفاق."
      },
      {
        "label": "Ceftriaxone + Metronidazole (أو Piperacillin-Tazobactam)",
        "is_correct": true,
        "feedback": "صحيح 100% (SIS/IDSA): تغطية العصيات سالبة الغرام المعوية + اللاهوائيات (Bacteroides fragilis)."
      },
      {
        "label": "Cefazolin وحده",
        "is_correct": false,
        "feedback": "لا يغطي *Bacteroides fragilis* اللاهوائية."
      }
    ]
  },
  {
    "id": 52,
    "category": "البطن والجهاز الهضمي",
    "title": "التهاب صفاق جرثومي تلقائي (SBP) في مريض تشمع كبد",
    "patient": "مريض تشمع كبد واستسقاء، حمى وألم بطني، بزل الاستسقاء: PMN = 620 cell/µL.",
    "drugs": [
      {
        "label": "Metronidazole وحده",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام الهوائية."
      },
      {
        "label": "Ceftriaxone 2 g IV يومياً (أو Cefotaxime) + Albumin IV",
        "is_correct": true,
        "feedback": "صحيح 100% (AASLD): Ceftriaxone الخيار الذهبي لـ SBP، والألبومين يخفض الوفيات والفشل الكلوي!"
      },
      {
        "label": "Gentamicin IV",
        "is_correct": false,
        "feedback": "سمية كلوية شديدة جداً في مرضى تشمع الكبد!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي E. coli/Klebsiella."
      }
    ]
  },
  {
    "id": 53,
    "category": "البطن والجهاز الهضمي",
    "title": "عدوى Clostridioides difficile (نوبة أولى غير خاطفة)",
    "patient": "مريضة 60 سنة، إسهال مائي شديد بعد كورس Clindamycin، اختبار سموم C. diff موجب.",
    "drugs": [
      {
        "label": "Fidaxomicin PO أو Oral Vancomycin 125 mg QID لـ 10 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA 2021): الخياران الأولان المعتمدان (تراجع دور Metronidazole!)."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "خطأ شهير! Vancomycin الوريدي لا يعبر للمعة الأمعاء ولا يعالج C. diff!"
      },
      {
        "label": "Loperamide فقط",
        "is_correct": false,
        "feedback": "ممنوع في C. diff الشديدة (خطر تضخم القولون السمي!)."
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "يفاقم عدوى C. diff!"
      }
    ]
  },
  {
    "id": 54,
    "category": "البطن والجهاز الهضمي",
    "title": "عدوى C. difficile خاطفة (Fulminant — هبوط ضغط / شلل أمعاء)",
    "patient": "مسن 75 سنة بعدوى C. diff مع هبوط ضغط، لاكتات 4.5، وتوسع قولون (Ileus).",
    "drugs": [
      {
        "label": "Oral Metronidazole وحده",
        "is_correct": false,
        "feedback": "غير كافٍ إطلاقاً للحالة الخاطفة."
      },
      {
        "label": "Ciprofloxacin IV",
        "is_correct": false,
        "feedback": "لا يغطي C. diff ويفاقمها."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Oral Vancomycin 500 mg QID + IV Metronidazole (+ حقن شرجية Vancomycin)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): IV Metronidazole يصل عبر الدورة الدموية للقولون المشلول مع جرعة عالية من Vancomycin."
      }
    ]
  },
  {
    "id": 55,
    "category": "البطن والجهاز الهضمي",
    "title": "التهاب مرارة وقنوات صفراوية حاد (Acute Cholangitis — ثلاثي شاركو)",
    "patient": "سيدة 58 سنة، حمى ورعشة، يرقان، وألم ربع علوي أيمن (Charcot's Triad).",
    "drugs": [
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      },
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام."
      },
      {
        "label": "Piperacillin-Tazobactam (أو Ceftriaxone + Metronidazole) + ERCP",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية المعويات واللاهوائيات مع تصريف القناة الصفراوية."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير كافٍ لطارئ صفراوي."
      }
    ]
  },
  {
    "id": 56,
    "category": "البطن والجهاز الهضمي",
    "title": "التهاب رتج القولون الحاد المعقد (Complicated Diverticulitis)",
    "patient": "رجل 63 سنة، ألم ربع سفلي أيسر، حمى 39°C، وCT يظهر خراجاً صغيراً حول الرتج.",
    "drugs": [
      {
        "label": "Vancomycin PO",
        "is_correct": false,
        "feedback": "لـ C. diff فقط."
      },
      {
        "label": "Ceftriaxone + Metronidazole (أو Pip-Tazo) IV",
        "is_correct": true,
        "feedback": "صحيح 100%: يغطي E. coli واللاهوائيات القولونية."
      },
      {
        "label": "Cefazolin وحده",
        "is_correct": false,
        "feedback": "لا يغطي اللاهوائيات."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 57,
    "category": "البطن والجهاز الهضمي",
    "title": "استئصال جرثومة المعدة (H. pylori — العلاج الرباعي بالبزموت)",
    "patient": "رجل 44 سنة بقرحة اثني عشرية واختبار مستضد H. pylori البرازي موجب.",
    "drugs": [
      {
        "label": "PPI + Bismuth + Tetracycline + Metronidazole لـ 14 يوماً",
        "is_correct": true,
        "feedback": "صحيح 100% (ACG 2024): العلاج الرباعي بالبزموت هو الخط الأول المفضل مع ارتفاع مقاومة Clarithromycin."
      },
      {
        "label": "Amoxicillin وحده لـ 5 أيام",
        "is_correct": false,
        "feedback": "فشل علاجي مؤكد."
      },
      {
        "label": "Ciprofloxacin وحده",
        "is_correct": false,
        "feedback": "غير معتمد كخط أول."
      },
      {
        "label": "Vancomycin PO",
        "is_correct": false,
        "feedback": "لا يعالج H. pylori."
      }
    ]
  },
  {
    "id": 58,
    "category": "البطن والجهاز الهضمي",
    "title": "حمى التيفوئيد (Typhoid Fever — Salmonella Typhi)",
    "patient": "شاب 26 سنة، حمى متدرجة لـ 10 أيام، بطء قلب نسبي، وبقع وردية، ومزرعة دم: S. Typhi.",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي Salmonella سالبة الغرام."
      },
      {
        "label": "Clindamycin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد Salmonella."
      },
      {
        "label": "Penicillin V",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Ceftriaxone IV (أو Azithromycin PO للحالات غير المعقدة)",
        "is_correct": true,
        "feedback": "صحيح 100% (WHO): مع ارتفاع مقاومة الفلوروكينولونات، Ceftriaxone وAzithromycin هما الخياران الأضمن."
      }
    ]
  },
  {
    "id": 59,
    "category": "البطن والجهاز الهضمي",
    "title": "إسهال المسافرين الحاد المصحوب بحمى ودم في البراز (Dysentery)",
    "patient": "مسافر 34 سنة، إسهال دموي، حمى 38.8°C، ومغص شديد.",
    "drugs": [
      {
        "label": "Vancomycin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال للإسهال الغازي."
      },
      {
        "label": "Azithromycin 1 g PO جرعة واحدة (أو 500 mg لـ 3 أيام)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): يغطي *Campylobacter* و*Shigella* و*E. coli* بفعالية عالية."
      },
      {
        "label": "Metronidazole وحده",
        "is_correct": false,
        "feedback": "لا يغطي Campylobacter أو Shigella."
      }
    ]
  },
  {
    "id": 60,
    "category": "البطن والجهاز الهضمي",
    "title": "خراج كبدي أميبي (Amoebic Liver Abscess — Entamoeba histolytica)",
    "patient": "رجل 40 سنة، حمى، ألم ربع علوي أيمن، وسونار يظهر خراجاً كبدياً وحيداً ومضادات الأميبا موجبة.",
    "drugs": [
      {
        "label": "Ciprofloxacin وحده",
        "is_correct": false,
        "feedback": "غير فعال ضد Entamoeba."
      },
      {
        "label": "Metronidazole 750 mg TID لـ 7–10 أيام ثم Paromomycin (عامل لمعة)",
        "is_correct": true,
        "feedback": "صحيح 100%: Metronidazole يعالج الخراج النسيجي، وParomomycin يقضي على الأكياس في الأمعاء لمنع الانتكاس."
      },
      {
        "label": "Ceftriaxone وحده",
        "is_correct": false,
        "feedback": "لا يقتل الطفيلي الأميبي."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال ضد الأميبا."
      }
    ]
  },
  {
    "id": 61,
    "category": "النسائية والتوليد",
    "title": "التهاب المشيمة والسلى داخل الرحم (Chorioamnionitis)",
    "patient": "حامل في المخاض، تمزق أغشية منذ 20 ساعة، حرارة 38.8°C، وتسرع نبض الجنين 175.",
    "drugs": [
      {
        "label": "Ampicillin + Gentamicin IV (+ Clindamycin عند القيصرية)",
        "is_correct": true,
        "feedback": "صحيح 100% (ACOG): البروتوكول الذهبي لتغطية GBS وE. coli؛ واللاهوائيات تُضاف عند الولادة القيصرية."
      },
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "محظور في الحمل!"
      },
      {
        "label": "Ciprofloxacin IV",
        "is_correct": false,
        "feedback": "محظور في الحمل!"
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "لا يصل للرحم ولا الجنين."
      }
    ]
  },
  {
    "id": 62,
    "category": "النسائية والتوليد",
    "title": "التهاب بطانة الرحم بعد الولادة (Postpartum Endometritis)",
    "patient": "نفساء في اليوم الثالث بعد قيصرية، حرارة 39°C، ألم رحمي شديد، وهلاب كريه الرائحة.",
    "drugs": [
      {
        "label": "Amoxicillin وحده",
        "is_correct": false,
        "feedback": "لا يغطي اللاهوائيات المقاومة وسالبات الغرام جيداً."
      },
      {
        "label": "Azithromycin وحده",
        "is_correct": false,
        "feedback": "غير كافٍ لالتهاب بطانة الرحم."
      },
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام ولا اللاهوائيات."
      },
      {
        "label": "Clindamycin + Gentamicin IV",
        "is_correct": true,
        "feedback": "صحيح 100% (ACOG): المعيار الذهبي لتغطية العدوى متعددة الميكروبات واللاهوائيات الرحمية."
      }
    ]
  },
  {
    "id": 63,
    "category": "النسائية والتوليد",
    "title": "الوقاية من العقديات المجموعة ب أثناء المخاض (GBS Prophylaxis)",
    "patient": "حامل في المخاض النشط، مسحة GBS موجبة في الأسبوع 36، دون حساسية بنسلين.",
    "drugs": [
      {
        "label": "Gentamicin IV",
        "is_correct": false,
        "feedback": "لا يغطي GBS."
      },
      {
        "label": "Metronidazole IV",
        "is_correct": false,
        "feedback": "غير فعال ضد GBS."
      },
      {
        "label": "Penicillin G IV (5 ملايين وحدة ثم 2.5–3 ملايين كل 4 ساعات حتى الولادة)",
        "is_correct": true,
        "feedback": "صحيح 100% (ACOG): يمنع إنتان الوليد المبكر بـ GBS بنسبة > 90%."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "يجب أن تكون الوقاية وريدية أثناء المخاض فقط!"
      }
    ]
  },
  {
    "id": 64,
    "category": "النسائية والتوليد",
    "title": "التهاب الحوض الحاد (PID — Pelvic Inflammatory Disease) — مريضة خارجية",
    "patient": "شابة 26 سنة، ألم أسفل البطن، ألم عند تحريك عنق الرحم، وإفرازات قيحية، مستقرة.",
    "drugs": [
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      },
      {
        "label": "Ceftriaxone 500 mg IM جرعة واحدة + Doxycycline + Metronidazole PO لـ 14 يوماً",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC 2021): تغطية كاملة لـ Gonorrhea وChlamydia واللاهوائيات!"
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "لا يغطي الكلاميديا ولا السيلان المقاوم."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال لـ PID."
      }
    ]
  },
  {
    "id": 65,
    "category": "النسائية والتوليد",
    "title": "التهاب الثدي الجرثومي أثناء الرضاعة (Lactational Mastitis)",
    "patient": "مرضع بعد 3 أسابيع من الولادة، احمرار وسخونة وألم في ربع الثدي مع حمى 38.7°C.",
    "drugs": [
      {
        "label": "Dicloxacillin أو Cefalexin PO (مع استمرار الرضاعة!)",
        "is_correct": true,
        "feedback": "صحيح 100%: المسبب الأول *Staph aureus* وآمن تماماً للرضاعة (واستمرار التفريغ أساسي!)."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "يُتجنب في الرضاعة كخط أول."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي Staph aureus."
      },
      {
        "label": "إيقاف الرضاعة نهائياً",
        "is_correct": false,
        "feedback": "خطأ شائع! استمرار الرضاعة/الشفط ضروري لمنع الخراج."
      }
    ]
  },
  {
    "id": 66,
    "category": "النسائية والتوليد",
    "title": "السيلان غير المعقد (Uncomplicated Gonorrhea)",
    "patient": "شاب 24 سنة، إفرازات إحليلية قيحية، وفحص NAAT موجب لـ Neisseria gonorrhoeae.",
    "drugs": [
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "مقاومة واسعة جداً ولا يُستخدم للسيلان."
      },
      {
        "label": "Penicillin G",
        "is_correct": false,
        "feedback": "مقاومة عالية جداً."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال ضد السيلان."
      },
      {
        "label": "Ceftriaxone 500 mg IM جرعة واحدة (1 g إذا الوزن ≥ 150 kg)",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC 2021): العلاج الوحيد المعتمد كخط أول للسيلان."
      }
    ]
  },
  {
    "id": 67,
    "category": "النسائية والتوليد",
    "title": "عدوى الكلاميديا التناسلية (Chlamydia trachomatis) — غير حامل",
    "patient": "شابة 23 سنة غير حامل، فحص NAAT موجب لـ Chlamydia trachomatis.",
    "drugs": [
      {
        "label": "Amoxicillin وحده",
        "is_correct": false,
        "feedback": "ليس الخيار الأول لغير الحامل."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال ضد الكلاميديا."
      },
      {
        "label": "Doxycycline 100 mg PO BID لـ 7 أيام",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC 2021): أصبح Doxycycline الخيار الأول لفعاليته الأعلى (وللحامل: Azithromycin 1 g جرعة واحدة)."
      },
      {
        "label": "Ceftriaxone IM",
        "is_correct": false,
        "feedback": "يغطي السيلان ولا يغطي الكلاميديا!"
      }
    ]
  },
  {
    "id": 68,
    "category": "النسائية والتوليد",
    "title": "الزهري الأولي أو الثانوي (Primary/Secondary Syphilis)",
    "patient": "رجل 31 سنة بقرحة تناسلية غير مؤلمة (Chancre) واختبار RPR/FTA-ABS موجب.",
    "drugs": [
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Benzathine Penicillin G 2.4 مليون وحدة IM جرعة واحدة",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): العلاج الذهبي الوحيد لشفاء الزهري المبكر."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد الزهري."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد Treponema pallidum."
      }
    ]
  },
  {
    "id": 69,
    "category": "النسائية والتوليد",
    "title": "التهاب المهبل الجرثومي (Bacterial Vaginosis — BV)",
    "patient": "سيدة 29 سنة، إفرازات رمادية رقيقة برائحة سمكية وClue Cells موجبة.",
    "drugs": [
      {
        "label": "Metronidazole 500 mg PO BID لـ 7 أيام (أو جل مهبلي)",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): الخيار الأول لـ Gardnerella واللاهوائيات المهبلية."
      },
      {
        "label": "Fluconazole PO",
        "is_correct": false,
        "feedback": "للفطريات (Candida) وليس لـ BV!"
      },
      {
        "label": "Ceftriaxone IM",
        "is_correct": false,
        "feedback": "غير فعال لـ BV."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال لـ BV."
      }
    ]
  },
  {
    "id": 70,
    "category": "النسائية والتوليد",
    "title": "داء المشعرات المهبلية (Trichomoniasis)",
    "patient": "سيدة 33 سنة، إفرازات صفراء مخضرة رغوية وحكة، وفحص Trichomonas موجب.",
    "drugs": [
      {
        "label": "Fluconazole PO",
        "is_correct": false,
        "feedback": "مضاد فطري غير فعال ضد المشعرات."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد الطفيلي."
      },
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "غير فعال ضد Trichomonas."
      },
      {
        "label": "Metronidazole 500 mg PO BID لـ 7 أيام (مع علاج الشريك!)",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC 2021): نظام الـ 7 أيام للنساء أكثر فعالية من الجرعة الواحدة، وعلاج الشريك إلزامي."
      }
    ]
  },
  {
    "id": 71,
    "category": "الأطفال",
    "title": "التهاب الأذن الوسطى الحاد (Acute Otitis Media — AOM) في طفل",
    "patient": "طفل 3 سنوات، ألم أذن شديد، حمى 38.8°C، وطبلة أذن منتفخة محمرة.",
    "drugs": [
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "ليس الخط الأول لـ AOM."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي ممرضات الأذن."
      },
      {
        "label": "High-Dose Amoxicillin 80–90 mg/kg/day مقسمة مرتين",
        "is_correct": true,
        "feedback": "صحيح 100% (AAP): الجرعة العالية تتغلب على مقاومة S. pneumoniae بفعالية ممتازة."
      },
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "ممنوع كخط أول للأطفال ولا يغطي المكورات الرئوية جيداً."
      }
    ]
  },
  {
    "id": 72,
    "category": "الأطفال",
    "title": "إنتان الوليد المبكر (Early-Onset Neonatal Sepsis < 72 ساعة)",
    "patient": "وليد عمره 18 ساعة، صعوبة تنفس، خمول، وحمى أمومية أثناء الولادة.",
    "drugs": [
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير مناسب لإنتان الوليد."
      },
      {
        "label": "Ampicillin + Gentamicin IV",
        "is_correct": true,
        "feedback": "صحيح 100% (AAP): التآزر الذهبي لتغطية GBS وE. coli وListeria monocytogenes."
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "محظور لحديثي الولادة (خطر Kernicterus والترسب مع الكالسيوم!)."
      },
      {
        "label": "Ciprofloxacin IV",
        "is_correct": false,
        "feedback": "غير معتمد لحديثي الولادة."
      }
    ]
  },
  {
    "id": 73,
    "category": "الأطفال",
    "title": "التهاب لسان المزمار الحاد (Acute Epiglottitis — طارئ مجرى هواء)",
    "patient": "طفل 4 سنوات غير مطعّم، حرارة 40°C، سيلان لعاب، صرير، ووضعية Tripod.",
    "drugs": [
      {
        "label": "تأمين مجرى الهواء أولاً + Ceftriaxone IV (+ Vancomycin)",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية H. influenzae type b والمكورات بعد تأمين مجرى الهواء دون إثارة الطفل!"
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "يُمنع الفموي تماماً في طارئ انسداد مجرى الهواء!"
      },
      {
        "label": "Metronidazole IV",
        "is_correct": false,
        "feedback": "لا يغطي H. influenzae."
      },
      {
        "label": "Gentamicin وحده",
        "is_correct": false,
        "feedback": "غير مناسب."
      }
    ]
  },
  {
    "id": 74,
    "category": "الأطفال",
    "title": "الحمى القرمزية (Scarlet Fever — GAS)",
    "patient": "طفل 7 سنوات، التهاب حلق، لسان فراولي، وطفح جلدي خشن كورق الصنفرة.",
    "drugs": [
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "ممنوع وغير فعال."
      },
      {
        "label": "TMP-SMX PO",
        "is_correct": false,
        "feedback": "لا يقضي على GAS."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Amoxicillin أو Penicillin V PO لـ 10 أيام",
        "is_correct": true,
        "feedback": "صحيح 100%: يقضي على المكورات العقدية A ويمنع الحمى الروماتيزمية."
      }
    ]
  },
  {
    "id": 75,
    "category": "الأطفال",
    "title": "التهاب مسالك بولية حموي في رضيع (Febrile Pediatric UTI)",
    "patient": "رضيع 8 أشهر، حرارة 39.2°C دون بؤرة واضحة، تحليل بول: نيتريت وكريات بيض موجبة.",
    "drugs": [
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "ليس الخط الأول للرضّع."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي E. coli."
      },
      {
        "label": "Ceftriaxone IV أو Cefixime/Amoxicillin-Clavulanate PO حسب الحالة",
        "is_correct": true,
        "feedback": "صحيح 100% (AAP): يغطي E. coli بتركيز عالٍ في أنسجة الكلية لحمايتها من التندب."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "ممنوع في التهاب المسالك الحموي (لا يصل للكلية!)."
      }
    ]
  },
  {
    "id": 76,
    "category": "الأطفال",
    "title": "التهاب النسيج الخلوي حول الحجاج (Periorbital/Preseptal Cellulitis)",
    "patient": "طفل 5 سنوات، تورم واحمرار الجفن دون ألم في حركة العين أو جحوظ.",
    "drugs": [
      {
        "label": "Azithromycin وحده",
        "is_correct": false,
        "feedback": "مقاومة عالية."
      },
      {
        "label": "Amoxicillin-Clavulanate (أو Clindamycin + Cefdinir)",
        "is_correct": true,
        "feedback": "صحيح 100%: يغطي Staph وStrep وH. influenzae (وإذا كان Orbital Cellulitis ← Vancomycin + Ceftriaxone IV!)."
      },
      {
        "label": "Metronidazole وحده",
        "is_correct": false,
        "feedback": "لا يغطي المكورات الجلدية."
      },
      {
        "label": "Nitrofurantoin PO",
        "is_correct": false,
        "feedback": "للمسالك البولية فقط."
      }
    ]
  },
  {
    "id": 77,
    "category": "الأطفال",
    "title": "خراج خلف البلعوم (Retropharyngeal Abscess) في طفل",
    "patient": "طفل 3 سنوات، حمى، تيبس رقبة، صعوبة بلع، وCT يظهر خراجاً خلف البلعوم.",
    "drugs": [
      {
        "label": "Ampicillin-Sulbactam (أو Clindamycin + Ceftriaxone) IV",
        "is_correct": true,
        "feedback": "صحيح 100%: تغطية العقديات والعنقوديات واللاهوائيات الفموية مع تقييم جراحي."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير كافٍ لخراج عميق بالرقبة."
      },
      {
        "label": "Gentamicin وحده",
        "is_correct": false,
        "feedback": "لا يغطي اللاهوائيات ولا المكورات."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 78,
    "category": "الأطفال",
    "title": "التهاب رئوي مكتسب من المجتمع في طفل 4 سنوات (خارجي)",
    "patient": "طفل 4 سنوات مطعّم، حمى، تسرع تنفس، وارتشاح رئوي، SpO2 96%.",
    "drugs": [
      {
        "label": "Ciprofloxacin PO",
        "is_correct": false,
        "feedback": "ممنوع كخط أول للأطفال."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير مبرر لـ CAP خارجي بسيط."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "High-Dose Amoxicillin 90 mg/kg/day PO",
        "is_correct": true,
        "feedback": "صحيح 100% (PIDS/IDSA): الخيار الأول لتغطية S. pneumoniae في الأطفال < 5 سنوات."
      }
    ]
  },
  {
    "id": 79,
    "category": "الأطفال",
    "title": "التهاب رئوي لانمطي (Mycoplasma) في مراهق 14 سنة",
    "patient": "مراهق 14 سنة، سعال جاف مستمر منذ 10 أيام، حرارة خفيفة، وارتشاح خلالي منتشر.",
    "drugs": [
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد الميكوبلازما."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال ضد الميكوبلازما."
      },
      {
        "label": "Azithromycin PO لـ 5 أيام (أو Doxycycline)",
        "is_correct": true,
        "feedback": "صحيح 100%: الماكروليدات والدوكسيسيكلين هي العلاج النوعي لـ Mycoplasma pneumoniae."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "الميكوبلازما بلا جدار خلوي فلا تستجيب لأي بيتالاكتام!"
      }
    ]
  },
  {
    "id": 80,
    "category": "الأطفال",
    "title": "التهاب ملتحمة قيحي وليدي بالكلاميديا (Chlamydial Conjunctivitis)",
    "patient": "وليد عمره 12 يوماً، إفرازات عينية قيحية، وفحص الكلاميديا موجب.",
    "drugs": [
      {
        "label": "Doxycycline PO",
        "is_correct": false,
        "feedback": "محظور لحديثي الولادة."
      },
      {
        "label": "Erythromycin أو Azithromycin PO (وليس قطرة فقط!)",
        "is_correct": true,
        "feedback": "صحيح 100% (AAP): العلاج الفموي الجهازي إلزامي لمنع تطور التهاب رئوي بالكلاميديا!"
      },
      {
        "label": "قطرة عينية فقط",
        "is_correct": false,
        "feedback": "لا تمنع الالتهاب الرئوي بالكلاميديا!"
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "يغطي السيلان ولا يغطي الكلاميديا."
      }
    ]
  },
  {
    "id": 81,
    "category": "المقاومة والترشيد",
    "title": "وقاية جراحية لمريض لديه حساسية بنسلين (طفح جلدي سابق)",
    "patient": "رجل 55 سنة مقبل على عملية استبدال مفصل ركبة، لديه حساسية سابقة من Amoxicillin.",
    "drugs": [
      {
        "label": "Cefazolin 2 g IV قبل الشق الجراحي بـ 30–60 دقيقة",
        "is_correct": true,
        "feedback": "صحيح 100% (AAAAI 2022): Cefazolin له سلسلة جانبية R1 فريدة تماماً لا تتصالب مع أي بنسلين وهو الأفضل للوقاية الجراحية!"
      },
      {
        "label": "Vancomycin وحده روتينياً",
        "is_correct": false,
        "feedback": "أقل فعالية ضد MSSA ويزيد عدوى الجرح والسمية الكلوية."
      },
      {
        "label": "Metronidazole وحده",
        "is_correct": false,
        "feedback": "لا يغطي Staph/Strep الجلدية."
      },
      {
        "label": "Azithromycin IV",
        "is_correct": false,
        "feedback": "غير معتمد للوقاية الجراحية العظمية."
      }
    ]
  },
  {
    "id": 82,
    "category": "المقاومة والترشيد",
    "title": "عدوى رئوية ببكتيريا Stenotrophomonas maltophilia في ICU",
    "patient": "مريض ICU على Meropenem منذ أسبوعين، مزرعة البلغم: Stenotrophomonas maltophilia.",
    "drugs": [
      {
        "label": "زيادة جرعة Meropenem",
        "is_correct": false,
        "feedback": "مقاومة طبيعية 100% للكاربابينيمات!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام."
      },
      {
        "label": "Cefazolin IV",
        "is_correct": false,
        "feedback": "مقاوم تماماً."
      },
      {
        "label": "TMP-SMX (جرعة عالية) أو Levofloxacin / Minocycline",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA AMR): Stenotrophomonas مقاومة طبيعياً لجميع الكاربابينيمات، وTMP-SMX هو الخط الأول!"
      }
    ]
  },
  {
    "id": 83,
    "category": "المقاومة والترشيد",
    "title": "تجرثم دم ببكتيريا Acinetobacter baumannii المقاومة للكاربابينيم (CRAB)",
    "patient": "مريض ICU، مزرعة دم: CRAB حساسة لـ Sulbactam وColistin.",
    "drugs": [
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "مقاوم تماماً."
      },
      {
        "label": "Azithromycin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Sulbactam-Durlobactam (أو High-Dose Ampicillin-Sulbactam + عامل ثانٍ)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA AMR 2024): Sulbactam هو العمود الفقري لعلاج CRAB."
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "مقاوم تماماً."
      }
    ]
  },
  {
    "id": 84,
    "category": "المقاومة والترشيد",
    "title": "تحويل مبكر من الوريدي للفموي (IV-to-PO Switch)",
    "patient": "مريض CAP مستقر منذ 48 ساعة، بلا حمى، يتنفس جيداً، ويأكل، على Levofloxacin IV.",
    "drugs": [
      {
        "label": "التحويل إلى Vancomycin PO",
        "is_correct": false,
        "feedback": "لا يُمتص من الأمعاء!"
      },
      {
        "label": "التحويل فوراً إلى Levofloxacin 750 mg PO بنفس الجرعة",
        "is_correct": true,
        "feedback": "صحيح 100% (Stewardship): التوافر الحيوي لـ Levofloxacin الفموي ~99% يعادل الوريدي ويقلل عدوى القساطر!"
      },
      {
        "label": "إبقاء الوريدي 10 أيام كاملة",
        "is_correct": false,
        "feedback": "يزيد خطر CLABSI/التهاب الوريد ومدة التنويم بلا فائدة."
      },
      {
        "label": "إيقاف المضاد تماماً بعد يومين",
        "is_correct": false,
        "feedback": "مدة ناقصة (CAP يحتاج 5 أيام على الأقل)."
      }
    ]
  },
  {
    "id": 85,
    "category": "المقاومة والترشيد",
    "title": "تجنب الجمع الكلوي السام (Vancomycin + Piperacillin-Tazobactam)",
    "patient": "مريض بحاجة لتغطية تجريبية لـ MRSA + Pseudomonas ولديه قصور كلوي خفيف.",
    "drugs": [
      {
        "label": "Vancomycin + Cefepime (بدلاً من Pip-Tazo)",
        "is_correct": true,
        "feedback": "صحيح 100%: الجمع بين Vancomycin + Pip-Tazo يضاعف إصابة الكلى الحادة (AKI) 3 أضعاف مقارنة بـ Cefepime!"
      },
      {
        "label": "Vancomycin + Gentamicin + Pip-Tazo",
        "is_correct": false,
        "feedback": "أعلى تركيبة سامة للكلى في المستشفى!"
      },
      {
        "label": "Vancomycin وحده",
        "is_correct": false,
        "feedback": "لا يغطي Pseudomonas."
      },
      {
        "label": "Cefazolin وحده",
        "is_correct": false,
        "feedback": "لا يغطي MRSA ولا Pseudomonas."
      }
    ]
  },
  {
    "id": 86,
    "category": "المقاومة والترشيد",
    "title": "عدوى بـ Pseudomonas aeruginosa متعددة المقاومة (DTR-Pseudomonas)",
    "patient": "مريض ICU، مزرعة: Pseudomonas مقاومة لـ Pip-Tazo وCefepime وMeropenem.",
    "drugs": [
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "لا يغطي Pseudomonas أصلاً."
      },
      {
        "label": "Ertapenem IV",
        "is_correct": false,
        "feedback": "فخ شهير! Ertapenem هو الكاربابينيم الوحيد الذي لا يغطي Pseudomonas!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام."
      },
      {
        "label": "Ceftolozane-Tazobactam أو Ceftazidime-Avibactam",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA AMR): الجيل الحديث المعتمد لـ DTR-Pseudomonas بأقل سمية كلوية."
      }
    ]
  },
  {
    "id": 87,
    "category": "المقاومة والترشيد",
    "title": "مريض يتناول Linezolid + SSRI (Fluoxetine) وظهر لديه هياج ورمع عضلي",
    "patient": "مريض على Linezolid منذ 5 أيام مع Fluoxetine، حرارة 39°C، تعرق، وClonus.",
    "drugs": [
      {
        "label": "إضافة Tramadol للألم",
        "is_correct": false,
        "feedback": "Tramadol يفاقم متلازمة السيروتونين أيضاً!"
      },
      {
        "label": "إعطاء Meropenem",
        "is_correct": false,
        "feedback": "لا يعالج متلازمة السيروتونين ولا يغطي MRSA/VRE."
      },
      {
        "label": "إيقاف Linezolid فوراً (متلازمة السيروتونين!) والتحويل لبديل مثل Daptomycin/Vancomycin",
        "is_correct": true,
        "feedback": "صحيح 100%: Linezolid مثبط MAO ضعيف ويسبب متلازمة سيروتونين قاتلة مع SSRIs!"
      },
      {
        "label": "رفع جرعة Linezolid",
        "is_correct": false,
        "feedback": "يفاقم التسمم السيروتونيني القاتل!"
      }
    ]
  },
  {
    "id": 88,
    "category": "المقاومة والترشيد",
    "title": "مدة العلاج المثلى لالتهاب الرئة المرتبط بالتنفس الصناعي (VAP) المستجيب",
    "patient": "مريض VAP تحسن سريرياً بالكامل بعد 5 أيام من المضاد المناسب.",
    "drugs": [
      {
        "label": "تغيير المضاد لـ Colistin",
        "is_correct": false,
        "feedback": "غير مبرر إطلاقاً."
      },
      {
        "label": "إكمال 7 أيام فقط ثم الإيقاف (IDSA/ATS)",
        "is_correct": true,
        "feedback": "صحيح 100%: الدراسات الكبرى أثبتت أن 7 أيام تعادل 14 يوماً في الفعالية مع مقاومة وسمية أقل بكثير!"
      },
      {
        "label": "الاستمرار 21 يوماً للاحتياط",
        "is_correct": false,
        "feedback": "يزيد المقاومة وC. diff بلا أي فائدة سريرية."
      },
      {
        "label": "الإيقاف في اليوم الثالث",
        "is_correct": false,
        "feedback": "قصير جداً وقد يسبب انتكاساً."
      }
    ]
  },
  {
    "id": 89,
    "category": "المقاومة والترشيد",
    "title": "مريض يعاني من سمية عصبية (تخليط ورعشة/تشنج) على Cefepime مع قصور كلوي",
    "patient": "مسن 76 سنة بقصور كلوي (CrCl 25)، تلقّى Cefepime بجرعة كاملة فظهر هذيان وMyoclonus.",
    "drugs": [
      {
        "label": "إيقاف Cefepime فوراً (Cefepime Neurotoxicity) وتعديل المضاد كلوياً",
        "is_correct": true,
        "feedback": "صحيح 100%: Cefepime يسبب اعتلالاً دماغياً وتشنجات غير اختلاجية عند تراكمه في القصور الكلوي!"
      },
      {
        "label": "إضافة Midazolam والاستمرار بنفس الجرعة",
        "is_correct": false,
        "feedback": "لا يعالج السبب الدوائي السام."
      },
      {
        "label": "رفع جرعة Cefepime",
        "is_correct": false,
        "feedback": "يفاقم السمية الدماغية القاتلة."
      },
      {
        "label": "إعطاء Vancomycin",
        "is_correct": false,
        "feedback": "لا يحل سمية Cefepime."
      }
    ]
  },
  {
    "id": 90,
    "category": "المقاومة والترشيد",
    "title": "التقليص العلاجي (De-escalation) في بيلة جرثومية لا عرضية لمسن",
    "patient": "رجل 78 سنة بلا أي أعراض بولية أو حمى، أُجري له تحليل بول روتيني فظهرت E. coli.",
    "drugs": [
      {
        "label": "Ciprofloxacin لـ 7 أيام",
        "is_correct": false,
        "feedback": "علاج غير مبرر يسبب مقاومة وC. diff وأذى للمسن."
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "غير مستطب إطلاقاً."
      },
      {
        "label": "Nitrofurantoin لـ 14 يوماً",
        "is_correct": false,
        "feedback": "غير مستطب."
      },
      {
        "label": "لا يُعطى أي مضاد حيوي! (Asymptomatic Bacteriuria)",
        "is_correct": true,
        "feedback": "صحيح 100% (IDSA): البيلة الجرثومية اللاعرضية لا تُعالج إلا في **الحوامل** أو **قبل إجراءات المسالك البولية النازفة**!"
      }
    ]
  },
  {
    "id": 91,
    "category": "المدارية والنوعية",
    "title": "الحمى المالطية (Brucellosis) في بالغ غير حامل",
    "patient": "راعي أغنام 38 سنة، حمى متموجة، تعرق ليلي، ألم مفاصل، واختبار Brucella موجب.",
    "drugs": [
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد البروسيلا."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال ضد البروسيلا."
      },
      {
        "label": "Doxycycline PO لـ 6 أسابيع + Gentamicin IV (أو Rifampin PO لـ 6 أسابيع)",
        "is_correct": true,
        "feedback": "صحيح 100% (WHO): العلاج الثنائي لمدة 6 أسابيع ضروري لمنع الانتكاس."
      },
      {
        "label": "Amoxicillin لـ 5 أيام",
        "is_correct": false,
        "feedback": "انتكاس شبه مؤكد!"
      }
    ]
  },
  {
    "id": 92,
    "category": "المدارية والنوعية",
    "title": "حمى التيفوس / الريكتسيا (Rickettsial Infection / RMSF)",
    "patient": "مريض بحمى شديدة، صداع، وطفح حبري يبدأ بالمعصمين والكاحلين بعد لدغة قرادة.",
    "drugs": [
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Doxycycline PO/IV فوراً (حتى للأطفال دون انتظار التحليل!)",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): Doxycycline هو العلاج المنقذ للحياة لجميع الأعمار في الريكتسيا؛ التأخير قاتل!"
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "البيتالاكتام غير فعالة إطلاقاً ضد الريكتسيا!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 93,
    "category": "المدارية والنوعية",
    "title": "الكوليرا الشديدة (Severe Cholera — Vibrio cholerae)",
    "patient": "مريض بإسهال مائي غزير «كماء الأرز» وجفاف شديد في منطقة وباء.",
    "drugs": [
      {
        "label": "إنعاش سوائل فوري (ORS/RL) + Doxycycline 300 mg جرعة واحدة (أو Azithromycin)",
        "is_correct": true,
        "feedback": "صحيح 100% (WHO): السوائل تنقذ الحياة أولاً، وDoxycycline/Azithromycin يختصران مدة الإسهال للنصف."
      },
      {
        "label": "Vancomycin PO",
        "is_correct": false,
        "feedback": "غير فعال ضد الكوليرا."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "لا يغطي Vibrio cholerae."
      },
      {
        "label": "Cefazolin IV",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 94,
    "category": "المدارية والنوعية",
    "title": "داء البريميات الشديد (Severe Leptospirosis — Weil's Disease)",
    "patient": "مزارع تعرض لمياه فيضان، حمى، يرقان، فشل كلوي، واحمرار ملتحمة.",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال ضد اللولبيات."
      },
      {
        "label": "Gentamicin وحده",
        "is_correct": false,
        "feedback": "سمية كلوية في مريض فشل كلوي!"
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Ceftriaxone IV أو Penicillin G IV (وللحالات الخفيفة: Doxycycline PO)",
        "is_correct": true,
        "feedback": "صحيح 100% (WHO/CDC): فعال جداً في المرحلة الحادة لإنقاذ الكلى والكبد."
      }
    ]
  },
  {
    "id": 95,
    "category": "المدارية والنوعية",
    "title": "السل الرئوي النشط الجديد (Active Pulmonary TB — المرحلة المكثفة)",
    "patient": "شاب 30 سنة، سعال مزمن مع نفث دموي، تعرق ليلي، ولطاخة بلغم AFB موجبة.",
    "drugs": [
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "غير فعال ضد عصية السل."
      },
      {
        "label": "Amoxicillin-Clavulanate",
        "is_correct": false,
        "feedback": "ليس علاجاً قياسياً للسل."
      },
      {
        "label": "RIPE (Rifampin + Isoniazid + Pyrazinamide + Ethambutol) لـ شهرين ثم RI لـ 4 شهور + Pyridoxine B6",
        "is_correct": true,
        "feedback": "صحيح 100% (WHO): النظام الرباعي القياسي لمنع المقاومة، وفيتامين B6 يمنع اعتلال الأعصاب بـ INH."
      },
      {
        "label": "Isoniazid وحده",
        "is_correct": false,
        "feedback": "يسبب مقاومة سريعة جداً (MDR-TB)!"
      }
    ]
  },
  {
    "id": 96,
    "category": "المدارية والنوعية",
    "title": "الملاريا الشديدة المهددة للحياة (Severe Plasmodium falciparum Malaria)",
    "patient": "مريض عائد من منطقة موبوءة، حمى، غيبوبة (ملاريا دماغية)، وطفيليات 8%.",
    "drugs": [
      {
        "label": "Metronidazole IV",
        "is_correct": false,
        "feedback": "غير فعال ضد الملاريا."
      },
      {
        "label": "IV Artesunate فوراً (في الساعة 0 و12 و24 ثم يومياً)",
        "is_correct": true,
        "feedback": "صحيح 100% (WHO): Artesunate الوريدي هو العلاج الذهبي الأسرع والأكثر خفضاً للوفيات في الملاريا الشديدة!"
      },
      {
        "label": "Chloroquine PO",
        "is_correct": false,
        "feedback": "مقاومة واسعة لـ P. falciparum ولا يُعطى فموياً في الغيبوبة!"
      },
      {
        "label": "Ceftriaxone وحده",
        "is_correct": false,
        "feedback": "لا يقتل طفيلي الملاريا."
      }
    ]
  },
  {
    "id": 97,
    "category": "المدارية والنوعية",
    "title": "الجمرة الخبيثة الجلدية (Cutaneous Anthrax — Bacillus anthracis)",
    "patient": "عامل جلود، قرحة جلدية غير مؤلمة بقشرة سوداء (Black Eschar) ووذمة محيطة.",
    "drugs": [
      {
        "label": "Ciprofloxacin أو Doxycycline PO",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): الخط الأول المعتمد لـ Bacillus anthracis."
      },
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "مقاومة طبيعية للسيفالوسبورينات!"
      },
      {
        "label": "TMP-SMX PO",
        "is_correct": false,
        "feedback": "مقاوم لـ B. anthracis."
      },
      {
        "label": "Metronidazole PO",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  },
  {
    "id": 98,
    "category": "المدارية والنوعية",
    "title": "داء المقوسات الدماغي في مريض HIV (Cerebral Toxoplasmosis — CD4 < 100)",
    "patient": "مريض HIV بـ CD4 = 45، تشنجات، وMRI يظهر آفات حلقية متعددة معززة للصبغة.",
    "drugs": [
      {
        "label": "Ceftriaxone IV",
        "is_correct": false,
        "feedback": "لا يغطي الطفيلي."
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Fluconazole IV",
        "is_correct": false,
        "feedback": "مضاد فطري وليس للطفيليات."
      },
      {
        "label": "Pyrimethamine + Sulfadiazine + Leucovorin (أو High-Dose TMP-SMX)",
        "is_correct": true,
        "feedback": "صحيح 100% (NIH/IDSA): العلاج النوعي لـ Toxoplasma gondii (وLeucovorin يحمي نخاع العظم!)."
      }
    ]
  },
  {
    "id": 99,
    "category": "المدارية والنوعية",
    "title": "التهاب الرئة بالمتكيسة الجؤجؤية (PCP Pneumonia — HIV بـ CD4 < 200)",
    "patient": "مريض HIV بـ CD4 = 60، سعال جاف، نقص أكسجة شديد (PaO2 58)، وLDH مرتفع.",
    "drugs": [
      {
        "label": "Fluconazole IV",
        "is_correct": false,
        "feedback": "غير فعال ضد PCP!"
      },
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "High-Dose TMP-SMX IV/PO لـ 21 يوماً + Prednisone (لأن PaO2 < 70)",
        "is_correct": true,
        "feedback": "صحيح 100% (NIH/IDSA): TMP-SMX الخط الأول، والستيرويد يخفض الوفيات عند نقص الأكسجة!"
      },
      {
        "label": "Ceftriaxone + Azithromycin",
        "is_correct": false,
        "feedback": "لا يغطي Pneumocystis jirovecii!"
      }
    ]
  },
  {
    "id": 100,
    "category": "المدارية والنوعية",
    "title": "الطاعون أو التولاريميا الحادة (Plague / Tularemia)",
    "patient": "مريض بعد لدغة برغوث/تماس قوارض، حمى عالية وعقدة إربية متورمة مؤلمة جداً (Bubo).",
    "drugs": [
      {
        "label": "Vancomycin IV",
        "is_correct": false,
        "feedback": "لا يغطي سالبات الغرام."
      },
      {
        "label": "Gentamicin أو Streptomycin IV (أو Doxycycline / Ciprofloxacin)",
        "is_correct": true,
        "feedback": "صحيح 100% (CDC): الأمينوغليكوزيدات والدوكسيسيكلين هي العلاج النوعي لـ Yersinia pestis وFrancisella tularensis."
      },
      {
        "label": "Amoxicillin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      },
      {
        "label": "Cefalexin PO",
        "is_correct": false,
        "feedback": "غير فعال."
      }
    ]
  }
];
