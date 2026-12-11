#!/bin/bash
cd ~/openmp-exoplanet-hunt-grup09/kod

echo "=== Z4 STRATEJİ TESTLERİ ==="
echo "Tarih: $(date)"

# Derleme fonksiyonu
build() {
    local yontem=$1
    echo "--- Derleme: $yontem ---"
    make -B bls_paralel YONTEM=$yontem 2>&1 | tail -3
}

# Test fonksiyonu
test_strateji() {
    local yontem=$1
    local girdi=$2
    echo ">>> $yontem | $girdi"
    OMP_NUM_THREADS=8 ./bls_paralel -i $girdi -o /dev/null --olc 2>&1 | grep -E "(süre|yıldız/s|yöntem)"
}

# Stratejiler
STRATEJILER=("dis_dinamik" "ic_paralel" "ice_ice" "taskloop")
GIRDILER=("G1-ffi.lcb" "G2-karisik.lcb" "G3-uzun.lcb")

for yontem in "${STRATEJILER[@]}"; do
    build $yontem
    for girdi in "${GIRDILER[@]}"; do
        test_strateji $yontem $girdi
    done
done

echo "=== TAMAMLANDI ==="
