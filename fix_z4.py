import re

with open('kod/bls_paralel.c', 'r') as f:
    content = f.read()

# 1. Prototip ekle (hepsini_isle öncesi)
content = re.sub(
    r'(^static void hepsini_isle\(void \*arg\))',
    r'static void hepsini_isle_taskloop(Is *is);\n\1',
    content,
    flags=re.MULTILINE
)

# 2. Main'de bench_olc çağrısını değiştir
content = content.replace(
    'bench_olc(hepsini_isle, &is);',
    'bench_olc(hepsini_isle_taskloop, &is);'
)

# 3. Main'de normal çağrıyı değiştir
content = content.replace(
    'hepsini_isle(&is);',
    'hepsini_isle_taskloop(&is);'
)

# 4. Fonksiyonu dosya sonuna ekle
new_func = '''

/* ------------------------------------------------------------------ taskloop stratejisi (Z4 Kazanan) */
static void hepsini_isle_taskloop(Is *is)
{
    const int n_yildiz = is->m;

    #pragma omp parallel
    {
        #pragma omp single
        {
            #pragma omp taskloop grainsize(1)
            for (int i = 0; i < n_yildiz; i++) {
                yildiz_ara(&is->y[i], is->a, &is->c[i]);
            }
        }
    }
}
'''

content = content + new_func

with open('kod/bls_paralel.c', 'w') as f:
    f.write(content)

print("✅ Düzenleme tamamlandı.")
