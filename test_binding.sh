#!/bin/bash
cd ~/openmp-exoplanet-hunt-grup09/kod

echo "=== İ5 BINDING TESTİ ==="
make -B bls_paralel YONTEM=dis_dinamik

for places in cores threads; do
    for bind in close spread; do
        echo ">>> OMP_PLACES=$places OMP_PROC_BIND=$bind"
        OMP_PLACES=$places OMP_PROC_BIND=$bind OMP_NUM_THREADS=8 ./bls_paralel -i G2-karisik.lcb -o /dev/null --olc 2>&1 | grep -E "(süre|yıldız/s|yöntem)"
    done
done
