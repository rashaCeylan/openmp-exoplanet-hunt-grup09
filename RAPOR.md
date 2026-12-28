# Ötegezegen Avı: Grup 09 Raporu

| Alan | Değer |
|---|---|
| Grup | 09 |
| Sözcü öğrenci no | 22\*\*\*010 |
| Depo | https://github.com/rashaCeylan/openmp-exoplanet-hunt-grup09 |
| Gerçek veri | Sektör 61, `grup09.lcb` |

## 1. Özet

Bu çalışmada BLS ile geçiş araması OpenMP kullanılarak paralelleştirilmiştir. Son stratejide yıldızlar tek bir thread takımına `schedule(dynamic,1)` ile dağıtılmakta, her yıldızın iç döngüleri `taskloop` görevlerine bölünmektedir. Bu strateji G2'de 6 fiziksel çekirdekle seri sürüme göre 4,67 kat hızlanmıştır (gcc). D kümesinde geri bulma oranı seri sürümle aynıdır (0,77). Sektör 61 diliminde 718 yıldız 84,4 saniyede işlenmiş ve 71 güçlü aday bulunmuştur.

## 2. Paralelleştirme stratejisi

**Z1 - Dış paralellik.** Yıldız döngüsü `schedule(dynamic,1)` ile paralelleştirilmiştir. Yıldızların nokta sayısı 1.200-55.000 aralığında değiştiği için statik dağılım yük dengesizliği yaratır. `static`, `dynamic,1`, `guided` schedule'ler G1, G2 ve G3'te test edilmiştir. Boşalan thread'e yeni bir yıldız verdiği için `dynamic,1` seçilmiştir. Karşılaştırma Tablo 6'dadır.

**Z2 - İç paralellik.** `yildiz_ara` içindeki periyot döngüsü paralelleştirilmiştir. Her periyot diğerlerinden bağımsızdır ve sonucunu yalnızca kendi `sr[k]` elemanına yazmaktadır. Katlamadaki S ve C dizileri paylaşılırsa yarış durumu oluşacağından her thread kendi tamponunu kullanmaktadır. Uzun periyotlar daha pahalı olduğu için `schedule(dynamic, 32)` seçilmiştir; 8-128 aralığındaki chunk boyutları arasındaki fark %2,5'in altındadır (`sonuc/chunk_ic.csv`, p = 12). Spektrum düzeltme döngülerinde iterasyon maliyeti eşit olduğundan `schedule(static)` kullanılmıştır. Spektrum seriyle bit düzeyinde aynıdır.

**Z3 - SDE indirgemesi.** En iyi periyot ve SDE tek bir paralel döngüde hesaplanmaktadır. Toplamlar `reduction(+:top, top2)` ile alınmıştır. OpenMP'nin `max` indirgemesi yalnızca değeri verdiğinden (değer, indeks) çifti için `declare reduction(argmax)` yazılmıştır. Eşitlikte küçük indeks seçildiği için bulunan periyot thread sayısından bağımsızdır. Toplama sırası değiştiğinden SDE son hanelerde farklı çıkabilmekte, fark 10<sup>-3</sup> sınırının altında kalmaktadır.

**Z4 - Strateji seçimi.** Üç strateji test edilmiştir: Sadece dış paralellik (Z1), sadece iç paralellik (Z2), iki düzeyin birleşimi (taskloop). Dış paralellik kısa yıldızlardan oluşan G1'de iyi ölçeklenmekte, tek yıldızlı G3'te ise yalnızca bir thread çalışmaktadır; G2'de süreyi en uzun yıldız belirlemektedir. İç paralellikte ise yıldız başına iş az olan G1'de paralel bölge ve eşzamanlama maliyeti öne çıkmaktadır. Bu nedenle iki düzey birleştirilmiştir. İlk sürümde her yıldız için iç paralel bölge açılmış (`omp_set_max_active_levels(2)`), ancak bu yöntem p yerine p<sup>2</sup> thread'e kadar çıkmıştır (p = 6'da 36 thread ölçülmüştür). Son sürümde tek bir thread takımı kullanılmaktadır: yıldızlar `parallel for schedule(dynamic,1)` ile dağıtılmakta, her yıldızın detrend ve periyot döngüleri `taskloop` ile görevlere bölünmektedir. Yıldızı kalmayan thread'ler döngü sonundaki bariyerde bu görevleri çalıştırdığından uzun yıldızlar paylaşılmakta, toplam thread sayısı p'yi aşmamaktadır (Tablo 6).

**İ1 - Simd vektörleştirme.** Katlamada faz kutusu indeksleri `#pragma omp simd` ile ayrı bir dizide hesaplanmakta, aynı kutuya düşen noktalar çakışabildiği için toplama ayrı ve seri bir döngüde yapılmaktadır. Kutu taramasında önce dalsız bir simd geçişiyle aday indeks aralığı `reduction(min/max)` ile bulunmakta, karşılaştırma yalnızca bu aralıkta yapılmaktadır. Sık örneklenmiş eğrilerde art arda noktalar aynı kutuya düştüğünden oluşan bellek bağımlılığı, toplamın yazmaçta tutulmasıyla kaldırılmıştır. Sonuçlar seriyle bit düzeyinde aynıdır. `-fopt-info-vec` çıktısı `sonuc/i1_vec.txt` dosyasında, süreler Tablo 6'dadır.

**İ2 - LPT sıralama.** Deneme periyodu sayısı gözlem süresiyle arttığından yıldızın maliyeti `n × T` olarak tahmin edilmiş ve yıldızlar `--lpt` ile azalan maliyet sırasında dağıtılmıştır. Sonuçlar `dynamic,1` ile bayt düzeyinde aynıdır. G2'de toplam süre en büyük yıldızın süresiyle sınırlı olduğundan, diğer girdilerde ise `dynamic,1` yükü zaten dengelediğinden kazanç ölçüm gürültüsü düzeyinde kalmıştır (Tablo 6). Taskloop stratejisinde pahalı yıldızların iç döngüleri boşta kalan thread'lerce paylaşıldığından LPT varsayılan yapılmamıştır.

**İ3 - Önceden binleme.** `--onbin 10` ardışık noktaları 10 dakikalık kutularda ortalamaktadır. Bu algoritmik bir iyileştirme olduğundan hızlanma tablolarına katılmamıştır. 30 dakikalık kadanslı G1'de süre değişmemiş, 2 dakikalık eğrilerde belirgin biçimde kısalmıştır; kazancın nokta sayısındaki azalmadan küçük olmasının nedeni detrend'in binlemeden önce yapılması ve kutu tarama maliyetinin nokta sayısına bağlı olmamasıdır. Kutu en kısa geçişten çok kısa olduğundan D kümesinde geri bulma ve yanlış alarm değişmemiştir (Tablo 7).

**İ4 - Detrend'in paralelleştirilmesi.** Seri kodda pencere sınırları bir önceki noktadan devam eden iki işaretçiyle bulunmakta, sonlu değerler `m++` ile sıkıştırılmaktadır. Bu bağımlılıkları kaldırmak için sınırlar her noktada ikili aramayla bulunmuş, medyanlar paralel döngüde ara diziye yazılmış, sıkıştırma ardından seri yapılmıştır. `secim` diziyi yerinde değiştirdiğinden her thread kendi tamponunu kullanmaktadır. İkili arama p = 1'de küçük bir ek maliyet getirmektedir; seri paya etkisi Tablo 5'tedir. D kümesinin çıktısı seriyle bayt düzeyinde aynıdır.

**İ5 - Thread bağlama.** `OMP_PLACES=cores/threads` ve `OMP_PROC_BIND=close/spread` birleşimleri fiziksel ve mantıksal işlemci sayısında, G1, G2 ve G3'te ölçülmüştür (`sonuc/i5_olcumler.csv`). Tüm sonuçlar doğrudur; ayarlar arasında belirgin bir süre farkı görülmemiştir. Ölçümler WSL2 sanal makinesinde alındığından thread'ler sanal işlemcilere bağlanmakta, bunların fiziksel çekirdeklere dağıtımını Windows yapmaktadır. Aynı çekirdeğe ve ayrı çekirdeklere bağlanan iki thread'in eşit sürede çalışması bunu desteklemektedir. Bu nedenle sonuç, bağlamanın etkisiz olduğunu göstermez; çok soketli bir sunucuda fark beklenebilir.

## 3. Ölçüm ortamı

**Tablo 1. Ölçüm ortamı**

| Alan | Değer |
|---|---|
| Sunucu / işlemci modeli | Kişisel bilgisayar, Intel Core i7-11600H, 16 GB bellek; Windows 11, WSL (Ubuntu 22.04) |
| Fiziksel çekirdek / mantıksal işlemci / NUMA düğümü | 6 / 12 / 1 |
| Çekirdek türleri (ör. P/E) ve frekans | Tek tür çekirdek (P/E ayrımı yok), 2,90 GHz temel frekans |
| Derleyiciler ve sürümleri | gcc 11.4.0, clang 14.0.0 |
| Derleme bayrakları | `-O3 -march=native -fopenmp` |
| `OMP_PLACES` / `OMP_PROC_BIND` | `cores` / `close` (İ5 dışındaki ölçümlerde) |
| Tekrar sayısı / raporlanan istatistik | 1 ısınma + 5 tekrar / medyan (gerçek dilim: tek koşu) |

Bilgisayarın yaklaşık iki kat yavaşladığı dönemlerde alınan ölçümler kullanılmamış, hız normale dönünce tekrarlanmıştır.

## 4. Süre ve hızlanma

**Tablo 2. Süre (s), girdi: G1-ffi, derleyici: gcc 11.4**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 8,12 | 5,27 | 5,37 | 5,26 | 5,29 |
| 2 | — | 3,04 | 3,03 | 3,10 | 3,10 |
| 4 | — | 1,88 | 1,84 | 1,87 | 1,81 |
| P_fiz = 6 | — | 1,45 | 1,40 | 1,44 | 1,40 |
| P_mant = 12 | — | 1,12 | 1,07 | 2,44 | 1,04 |

**Tablo 2. Süre (s), girdi: G2-karisik, derleyici: gcc 11.4**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 12,43 | 10,02 | 10,17 | 10,41 | 10,07 |
| 2 | — | 8,92 | 7,09 | 5,95 | 5,84 |
| 4 | — | 6,31 | 5,88 | 3,48 | 3,59 |
| P_fiz = 6 | — | 6,44 | 5,78 | 2,72 | 2,66 |
| P_mant = 12 | — | 5,76 | 5,72 | 2,28 | 2,10 |

**Tablo 2. Süre (s), girdi: G3-uzun, derleyici: gcc 11.4**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 6,39 | 5,28 | 5,24 | 5,34 | 5,19 |
| 2 | — | 5,20 | 5,11 | 3,11 | 3,07 |
| 4 | — | 5,17 | 5,21 | 1,88 | 1,89 |
| P_fiz = 6 | — | 5,44 | 5,31 | 1,41 | 1,45 |
| P_mant = 12 | — | 5,19 | 5,26 | 1,10 | 1,11 |

**Tablo 2. Süre (s), girdi: G1-ffi, derleyici: clang 14**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 6,85 | 7,90 | 7,88 | 8,38 | 8,23 |
| 2 | — | 4,59 | 4,57 | 4,63 | 4,51 |
| 4 | — | 2,81 | 2,83 | 2,78 | 2,72 |
| P_fiz = 6 | — | 2,16 | 2,11 | 2,20 | 2,07 |
| P_mant = 12 | — | 1,80 | 1,68 | 3,02 | 1,62 |

**Tablo 2. Süre (s), girdi: G2-karisik, derleyici: clang 14**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 11,57 | 9,42 | 9,27 | 9,68 | 9,37 |
| 2 | — | 8,14 | 6,29 | 5,52 | 5,49 |
| 4 | — | 5,77 | 5,20 | 3,28 | 3,22 |
| P_fiz = 6 | — | 5,75 | 5,21 | 2,43 | 2,61 |
| P_mant = 12 | — | 5,21 | 5,23 | 2,09 | 1,99 |

**Tablo 2. Süre (s), girdi: G3-uzun, derleyici: clang 14**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 5,97 | 4,62 | 4,58 | 4,64 | 4,60 |
| 2 | — | 4,69 | 4,65 | 2,66 | 2,71 |
| 4 | — | 4,62 | 4,61 | 1,55 | 1,66 |
| P_fiz = 6 | — | 4,69 | 4,71 | 1,21 | 1,28 |
| P_mant = 12 | — | 4,61 | 4,60 | 0,96 | 0,99 |

![Şekil 1](sekil/hizlanma.png)

**Şekil 1.** Seri sürüme göre hızlanma (gcc 11.4). Clang grafiği `sekil/hizlanma_clang.png` dosyasındadır.

**Tablo 3. Hızlanma S = T_seri / T_p ve verim E = S / p, p = P_fiz = 6**

| Girdi | Dış dyn.: S | Dış dyn.: E | İç: S | İç: E | Son strateji: S | Son strateji: E |
|---|---|---|---|---|---|---|
| G1-ffi, gcc | 5,79 | 0,96 | 5,64 | 0,94 | 5,78 | 0,96 |
| G2-karisik, gcc | 2,15 | 0,36 | 4,56 | 0,76 | 4,67 | 0,78 |
| G3-uzun, gcc | 1,20 | 0,20 | 4,53 | 0,76 | 4,41 | 0,74 |
| G1-ffi, clang | 3,24 | 0,54 | 3,11 | 0,52 | 3,31 | 0,55 |
| G2-karisik, clang | 2,22 | 0,37 | 4,77 | 0,80 | 4,44 | 0,74 |
| G3-uzun, clang | 1,27 | 0,21 | 4,94 | 0,82 | 4,67 | 0,78 |

**Tablo 4. Verim hızı, p = P_fiz = 6, son strateji, gcc.** "Katlama hızı" = Σ (n_kullanilan × n_periyot) / süre; çıktı CSV'sinden hesaplanmaktadır.

| Girdi | yıldız/s | katlama hızı (10⁹ nokta·periyot/s) |
|---|---|---|
| G1-ffi | 45,61 | 0,94 |
| G2-karisik | 3,01 | 1,93 |
| G3-uzun | 0,69 | 1,94 |

**Tablo 5. Karp–Flatt deneysel seri payı e = (1/S − 1/p) / (1 − 1/p), gcc**

| p | G2, son strateji: e | G3, iç: e | G3, iç + paralel detrend (İ4): e |
|---|---|---|---|
| 2 | −0,059 | 0,012 | −0,026 |
| 4 | 0,052 | 0,085 | 0,059 |
| P_fiz = 6 | 0,057 | 0,097 | 0,065 |
| P_mant = 12 | 0,093 | 0,127 | 0,097 |

**Tablo 6. Schedule ve strateji karşılaştırması, p = P_fiz = 6, süre (s), gcc**

| Strateji | G1-ffi | G2-karisik | G3-uzun |
|---|---|---|---|
| Dış, `static` | 1,45 | 6,44 | 5,44 |
| Dış, `dynamic,1` | 1,40 | 5,78 | 5,31 |
| Dış, `guided` | 1,39 | 5,87 | 5,55 |
| Dış, LPT + `dynamic,1` (İ2) | 1,39 | 5,68 | 6,05 |
| İç, chunk = 32 | 1,44 | 2,72 | 1,41 |
| Tek takım + taskloop (Z4), İ1 öncesi katlama | 1,95 | 3,21 | 1,60 |
| + `simd` (İ1), son strateji | 1,40 | 2,66 | 1,45 |

Son strateji p = 6'da G1, G2 ve G3'te sırasıyla 5,78, 4,67 ve 4,41 kat hızlanmıştır (gcc). Üç girdide de en iyi sürenin en çok %3 gerisindedir. Yalnızca dış paralellik G2'de yaklaşık 2,2'de doygunluğa ulaşmakta, tek yıldızlı G3'te ise hiç ölçeklenmemektedir. Yalnızca iç paralellik p = 12'de G1'de yavaşlamaktadır (1,44 s'den 2,44 s'ye). Son strateji 6'dan 12 thread'e geçişte yalnızca 1,3 kat hızlanmaktadır; eklenen thread'ler yeni çekirdek değil, aynı çekirdeği paylaşan mantıksal işlemcilerdir.

Hızlanmanın bir bölümü paralellikten değil, İ1'deki kod değişikliklerinden gelmektedir: son strateji p = 1'de gcc ile seri sürümden 1,23–1,54 kat hızlıdır. p = 1 süresi temel alındığında p = 6'daki hızlanma 3,6–3,8'dir. Tablo 5'te p = 2 değerlerinin eksi çıkmasının nedeni de budur. e değerinin p ile artması, sabit bir seri paydan çok thread sayısıyla büyüyen maliyetlere (eşzamanlama, ortak bellek ve önbellek kullanımı) işaret etmektedir. İ4, G3'te p = 6 için e değerini 0,097'den 0,065'e düşürmüştür.

Clang G2 ve G3'te gcc'ye yakın ya da ondan hızlı, G1'de ise yavaştır. Clang kutu taramasındaki `simd` döngüsünü vektörleştirememiştir (`sonuc/i1_vec_clang.txt`); tarama maliyetinin öne çıktığı kısa eğrilerdeki farkın olası nedeni budur.

## 5. Doğruluk ve geri bulma

**Tablo 7. Geri bulma (D-dogrulama, SDE ≥ 7)**

| Sürüm | S/N 5–10 | S/N 10–15 | S/N 15–25 | Tümü | Yanlış alarm | Süre (s), p = P_fiz |
|---|---|---|---|---|---|---|
| Seri referans | 0,44 | 0,86 | 0,85 | 0,77 | 1/70 | — |
| Paralel (son strateji) | 0,44 | 0,86 | 0,85 | 0,77 | 1/70 | 44,0 |
| Paralel + `--onbin 10` (İ3) | 0,44 | 0,86 | 0,85 | 0,77 | 1/70 | 20,2 |

Paralel sürümün D kümesi çıktısı seri referansla yıldız yıldız karşılaştırılmış ve 240 yıldızın tamamında uyumlu bulunmuştur (`degerlendir.py --ref`, `dogru=1`); bu nedenle geri bulma oranları ve yanlış alarm sayısı seri sürümle aynıdır. `--onbin 10` bazı yıldızlarda bulunan periyodu değiştirmiş, ancak geri bulma oranları ve yanlış alarm sayısı aynı kalmıştır. Paralel çıktı `sonuc/D_adaylar.csv` dosyasındadır.

## 6. Gerçek veri sonucu

**Tablo 8. Dilim sonucu**

| Alan | Sentetik prova | Gerçek sektör |
|---|---|---|
| Grup / sektör | 09 / sentetik | 09 / 61 |
| Dilimdeki TIC sayısı / indirilen / atlanan | 100 / - / - | 718 / 718 / 0 |
| Toplam nokta sayısı | 1.754.368 | 11.196.902 |
| Süre (s), p = P_fiz | 26,6 | 84,4 |
| Güçlü aday sayısı | 52 | 71 |
| Bilinen TOI geri bulma (bulunan / dilimdeki) | 29 / 36 | 19 / 24 |
| `yanlis_pozitif_adayi` / `incelenecek` | 8 / 18 | 44 / 15 |

**Tablo 9. İnceleme formları özeti**

| TIC | Periyot (g) | Derinlik (ppm) | SDE | Bayraklar | Grubun kararı |
|---|---|---|---|---|---|
| 173322970 | 12,0291 | 15.142 | 9,62 | yok | Aletsel: anlar veri kenarında ve boşlukta |
| 279056282 | 0,5394 | 3.959 | 8,95 | yok | Yıldız değişkenliği: 2,6 saatlik sürekli dalga |
| 150437899 | 0,5065 | 5.097 | 8,60 | yok | Yıldız değişkenliği: 2,4 saatlik sürekli dalga |
| 272086869 | 3,9840 | 12.681 | 8,45 | yok | Örten çift: V biçimli, faz 0,555 civarında ikinci düşüş |
| 443891444 | 0,5996 | 825 | 8,27 | yok | Yıldız değişkenliği: 4,8 saatlik sürekli dalga |
| 182938696 | 0,6230 | 218 | 8,04 | yok | Yıldız değişkenliği: 50-60 dakikalık salınımlar |
| 1604040 | 12,0147 | 5.333 | 7,89 | yok | Aletsel: anlar veri kenarında ve boşlukta |
| 265137967 | 0,8248 | 487 | 7,85 | yok | Belirsiz: sığ ve geniş düşüş, yıldız değişkenliği dışlanamıyor |
| 179305059 | 0,6198 | 4.033 | 7,82 | yok | Yıldız değişkenliği: geniş ve yuvarlak düşüş |
| 379951339 | 11,9016 | 4.617 | 7,66 | yok | Aletsel: anlar veri kenarında ve boşlukta |
| 286156790 | 0,5812 | 6.961 | 7,63 | yok | Yıldız değişkenliği: 4,7 saatlik sürekli dalga |
| 452895993 | 1,6691 | 7.392 | 7,36 | yok | Örten çift: net geçişler, gezegen için fazla büyük |
| 382437417 | 11,8161 | 22.563 | 7,35 | yok | Aletsel: anlar veri kenarında ve boşlukta |
| 350654712 | 1,0705 | 194 | 7,34 | yok | Belirsiz: çok sığ sinyal |
| 261261490 | 3,5395 | 936 | 7,06 | yok | Gezegen adayı: 6 benzer geçiş, ikincil tutulma yok; ExoFOP'ta CTOI olarak kayıtlı |

Dilimdeki 15 aday formla incelenmiştir (`inceleme/`). En dikkat çekici aday TIC 261261490'dır: altı geçişin derinlikleri benzerdir ve ikincil tutulma görülmemektedir. Aday yeni değildir; ExoFOP'ta çok yakın bir periyotla CTOI olarak kayıtlıdır. TIC 272086869, V biçimi ve faz 0,555 civarındaki ikinci düşüş nedeniyle örten çift olarak değerlendirilmiştir. Diğer adayların çoğunda sinyal, yıldız değişkenliğinden ya da veri kenarlarından kaynaklanmaktadır.

## 7. Tartışma

Girdilerin darboğazları farklı olduğundan (G1'de çok sayıda kısa yıldız, G3'te tek uzun yıldız) tek düzeyli paralelliklerden hiçbiri üç girdide birden yeterli olmamıştır. İç içe paralellik ise `omp_set_max_active_levels(2)` olmadan hata vermeden tek thread ile çalıştığından bu sorunun fark edilmesi zaman almıştır. Sunucu sonuçları henüz bulunmadığından tablolardaki süreler tek bir kişisel bilgisayarda alınmıştır; mutlak süreler sunucuda farklı olacaktır. Beklenmeyen sonuçlardan ilki, İ1'in ilk sürümünün sık örneklenmiş eğrilerde yavaşlamasıdır. İkincisi, LPT ve chunk boyutunun süreyi ölçülebilir biçimde değiştirmemesidir. D kümesinde aktif yıldızlardaki geri bulma oranı sessiz yıldızlardakinden belirgin biçimde düşüktür; kayan medyan, yıldız aktivitesinin değişimini tam olarak temizleyememektedir. Daha fazla zaman olsaydı aktif yıldızlar için daha kısa bir detrend penceresi, Clang'ın vektörleştiremediği döngünün yeniden yazılması ve kayan medyanın artımlı hesaplanması denenirdi.

## 8. Görev dağılımı

**Tablo 10. Görev dağılımı**

| Öğrenci (ad, no: ilk 2 ve son 3 hane, ör. 23\*\*\*490) | Üstlendiği adımlar (Z/İ) | Ortak işe katkısı (indirme, prova, inceleme) |
|---|---|---|
| Rasha Muhammed Ali, 22\*\*\*010 | Z1, Z4 | Grup sözcülüğü, depo yönetimi, inceleme formları (5 aday) |
| Elanur Demircioğlu, 22\*\*\*354 | Z2, Z3, İ4, Z4 | Gerçek veri (grup09.lcb) indirme ve dilimin işlenmesi, Clang testi, inceleme formları (5 aday), Tablo 9, veri atıfları |
| Elif Duru Eken, 23\*\*\*507 | İ1, İ2, İ3, İ5 | Sınıf provası (sentetik grup 09 dilimi), D kümesi doğrulama, inceleme formları (5 aday), Tablo 8 |

## 9. Hazır kod ve yapay zekâ beyanı

**Hazır kod.** `kod/bls_seri.c` (BLS çekirdeği, detrend, SDE, aday özellikleri), `ortak/bench.h`,
`kod/Makefile` ve `kod/*.py` araçları ders deposundan alınmıştır. `kod/bls_paralel.c`, `bls_seri.c`
kopyalanarak oluşturulmuştur; grup tarafından eklenen kısımlar OpenMP yönergeleri (Z1–Z4), İ1'deki
katlama/tarama döngüsü değişiklikleri, İ2'deki LPT sıralaması ve `--lpt`/`--dis` seçenekleri ile
İ4'teki ikili aramalı detrend, İ5 için dış döngüde `schedule(runtime)`, `--ic` seçeneği ve `kod/i5_olcum.sh`, `kod/sunucu_olcum.sh` ölçüm betikleridir. BLS için hazır kütüphane (lightkurve, astropy vb.) kullanılmamıştır.
**Yapay zekâ.**
- Elanur Demircioğlu: Claude (Claude Code). Z2, Z3 ve İ4 kodunda hata ayıklama, OpenMP
  kavramlarının açıklanması, git komutları.
- Rasha Muhammed Ali: Claude. Z1 ve Z4 kodu, Z4 strateji karşılaştırma betikleri, inceleme formlarındaki ölçümler ve cevap taslakları, hata ayıklama ve git komutları.
- Elif Duru Eken: Claude (Claude Code). İ1'deki yazmaçta toplama ve aralıklı tarama fikirleri, İ2–İ5 kodunun ve ölçüm betiklerinin (`i5_olcum.sh`, `sunucu_olcum.sh`, `--ic` seçeneği) taslakları, hata ayıklama, İ1–İ3 rapor paragraflarının taslakları, inceleme formlarındaki yorumların taslakları ve git komutları. Kodlar öğrenci tarafından incelenip uygulanmış; ölçüm ve doğruluk kontrolleri öğrenci tarafından yapılmıştır.

## 10. Kaynaklar ve teşekkür

**Veri.** Gerçek dilimde TESS sektör 61'in SPOC 2 dakikalık ışık eğrileri (MAST, doi:[10.17909/t9-nmc8-f686](https://doi.org/10.17909/t9-nmc8-f686)), aday karşılaştırmasında ExoFOP-TESS TOI listesi (7 Aralık 2026 tarihli kopya) kullanılmıştır.

- G. Kovács, S. Zucker, T. Mazeh, "A box-fitting algorithm in the search for periodic transits," *Astronomy & Astrophysics*, 391, 369–377, 2002. doi:[10.1051/0004-6361:20020802](https://doi.org/10.1051/0004-6361:20020802)
- G. R. Ricker vd., "Transiting Exoplanet Survey Satellite (TESS)," *Journal of Astronomical Telescopes, Instruments, and Systems*, 1(1), 014003, 2015. doi:[10.1117/1.JATIS.1.1.014003](https://doi.org/10.1117/1.JATIS.1.1.014003)
- J. M. Jenkins vd., "The TESS science processing operations center," *Proc. SPIE* 9913, 99133E, 2016. doi:[10.1117/12.2233418](https://doi.org/10.1117/12.2233418)

*This work includes data collected by the TESS mission. Funding for the TESS mission is provided by NASA's Science Mission Directorate.*

*This research has made use of the Exoplanet Follow-up Observation Program (ExoFOP; doi:[10.26134/ExoFOP5](https://doi.org/10.26134/ExoFOP5)) website, which is operated by the California Institute of Technology, under contract with the National Aeronautics and Space Administration under the Exoplanet Exploration Program.*
