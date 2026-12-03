#!/bin/sh
# A mock sysfs GPIO tree in ./mock: the Raspberry Pi 4 header chip at base 0,
# as on kernels before 6.2. Pins are created as the programs export them.
mkdir -p mock/gpiochip0
echo pinctrl-bcm2711 > mock/gpiochip0/label
echo 0 > mock/gpiochip0/base
echo 58 > mock/gpiochip0/ngpio
