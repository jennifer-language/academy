use gpio;

def chip as gpio.Chip init gpio.open("/dev/gpiochip0");
defer gpio.close($chip);
gpio.setup($chip, 17, gpio.OUT);
gpio.write($chip, 17, 1);
gpio.release($chip, 17);
