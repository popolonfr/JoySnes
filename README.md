# 🎮 `JOYSNES`
 
 ## Description

Here are stored [**IPS**](https://www.msx.org/wiki/How_to_use_IPS_files) patches with documentation and utilities for the [**JoySnes**](https://www.msx.org/wiki/Popolon-fr_JoySNES) controller adapter. JoySnes allows you to use a Joypad or mouse for SNES ([**Super Nintendo Entertainment**](https://en.wikipedia.org/wiki/Super_Nintendo_Entertainment_System)) on MSX computer. This adapter adds features to the controller such as Auto-fire, swapping A-B buttons, button mirrors, settings save, Start button and Select button.

## Compatibility

It works on [**MSX**](https://fr.wikipedia.org/wiki/MSX), [**FM Towns**](https://en.wikipedia.org/wiki/FM_Towns), and [**X68000**](https://fr.wikipedia.org/wiki/Sharp_X68000); however, **EXTENDED** Mode is currently only supported on MSX, and no IPS patches are available for the other platforms.

The adapter is compatible with the [**8BitDo Retro Receiver**](https://shop.8bitdo.com/products/8bitdo-snes-adapter-bluetooth-snes-retro-receiver-super-nes) for [**SNES/SFC**](https://shop.8bitdo.com/products/8bitdo-sn30-pro-bluetooth-gamepad). As it draws approximately 100 mA, it is not recommended to use more than one adapter at a time, or to use it simultaneously with a mouse or an active joystick (i.e. one with electronic components that also draw power) connected to the other controller port. The MSX standard provides up to 50 mA per joystick port and 300 mA per cartridge slot.

---

<p align="left">
<img src="Pictures/Super_Famicom_Controller.jpg" width="400px"/>
</p>

---

## List of button combinations on the **SNES** controller
* **From version 1.0**
  * Press and hold **`X`** when switching on the machine enters **EXTENDED** mode.
  * Press and hold **`Y`** when switching on the machine enters **DEFAULT** mode.
  * Pressing \[**`L`** + **`SELECT`** + **`START`**] simultaneously swap \[**`L`** with **`R`**].
  * Pressing \[**`R`** + **`SELECT`** + **`START`**] simultaneously swap \[**`A`** with **`B`**] and swap \[**`X`** with **`Y`**].

* **Version 1.3 and above**
  * Pressing \[ **`R`** + **`L`** + **`SELECT`** + **`X`**] simultaneously enters **EXTENDED** mode.
  * Pressing \[ **`R`** + **`L`** + **`SELECT`** + **`Y`**] simultaneously enters **DEFAULT** mode.
  * Pressing \[**`R`** + **`L`** + **`SELECT`** + **`START`**] simultaneously swap \[**`Y`** with **`A`**].

    * With two combinations, almost every button (**`A`**, **`B`**, **`X`** and **`Y`**) can take the place of another.

  * Pressing \[**`R`** + **`START`** + (*Directional pad*)] simultaneously to change the **auto-fire** speed.
    * *Directional pad* :
      * **`DOWN`** : slow
      * **`LEFT`** : Medium
      * **`RIGHT`** : Speed
      * **`UP`** : More speed

  * Pressing \[ **`R`** + **`L`** + **`SELECT`** + **`A`**] simultaneously.
    * If you swap the buttons before using a patched game that enables the eight-button mode, then perform this button combination, **EXTENDED** Mode will use that configuration. To cancel, simply perform the same button combination again.

**Note**: With each change, the state is retained. The buttons must be held down for approximately 3 seconds to validate the combination. For more details, consult the [**documentation**](https://github.com/popolonfr/JoySnes/blob/main/JoySNES%20Documentation.pdf).

---

<p align="center">
<img src="Pictures/Image1.JPG" width="400px"/>
<img src="Pictures/Image2.JPG" width="400px"/>
</p>

<p align="center">
<img src="Pictures/Image4.JPG" width="400px"/>
<img src="Pictures/Image3.JPG" width="400px"/>
</p>

---

## Manufacturing details

### Required Materials
* **To build this adapter, you will need the following components**
  * A **Sega MegaDrive** (**Genesis**) controller cable or extension cable, with its male connector cut off.
  * A Super Famicom controller extension cable.
  * A **PIC16F630** microcontroller (or a compatible model).
  * A programmer, such as a **PICkit 3**.
  * An ABS enclosure, either a 40 × 20 × 11 mm model or an **LK-USB02** enclosure (available on **AliExpress**).
  * Two plastic cable ties.
Optionally, you can also use a small 2.54 mm pitch prototyping board with solder pads.

### Assembly Instructions
Start by cutting off the male connector of the **Super Famicom** extension cable, leaving approximately 80 mm of cable. Set aside the female end of this extension cable, as it can be reused later to build an adapter for reprogramming the microcontroller directly using the **PICkit** programmer.

Once the **Sega** and **Super Famicom** cables have been soldered to the **PIC** microcontroller, place the assembly inside the ABS enclosure. Using a small prototyping board is strongly recommended, as soldering wires directly to the microcontroller pins is not advisable.

You will need to enlarge one of the openings in the enclosure if you want to retain the original strain relief at the end of the Sega cable. Its diameter may also need to be reduced slightly to ensure that the assembly fits properly inside the enclosure without preventing it from closing.

Use the two cable ties inside the enclosure to secure the cables and prevent mechanical stress from being transferred to the solder joints and internal connections.
Next, apply a small amount of hot glue around the entry point of the **Super Famicom** cable to hold it in place and provide a neat finish.

Finally, you can optionally apply a small amount of clear glue along the edges of the enclosure before closing it, to keep both halves securely joined together.

<p align="center">
<img src="Pictures/Jsn Chip.png" width="400px"/>
</p>

### Programming the Microcontroller
To program the **PIC16F630**, you will need a compatible programmer, such as the **PICkit 3**. You can also use an adapter equipped with a **ZIF** (Zero Insertion Force) socket, which is often supplied with some programmers. This is preferable to using a solderless breadboard and jumper wires, as it makes inserting and removing the microcontroller much easier.

Simply connect the corresponding programmer pins to the **PIC16F630** pins, following the pinout described below.

The supplied source code was assembled using **MPLAB X IDE** version **5.30**. Download and install this version if you want to compile the program yourself.

If you use the supplied **.hex** file directly, you can program the microcontroller using **MPLAB IPE** without opening the project or compiling the source code. However, if you want to modify or recompile the program, you will need to open the project in **MPLAB X IDE**, assemble the source code, and then program the chip.

#### Important: Preserving the Calibration Value
Before programming the microcontroller, it is strongly recommended that you read its contents and write down the value stored at the last memory address (**0x3FF**). On the **PIC16F630**, this is the internal oscillator calibration value, which may be erased during a programming operation.

Please note that the address of this value and the restoration procedure may vary depending on the microcontroller model. If you use a different chip, consult its datasheet to identify the exact memory location of the calibration value.

If this value is lost, it can be manually restored in the source code at the designated location near the end of the source file (currently commented out). You will then need to recompile the program using **MPLAB X IDE** and reprogram the microcontroller.

If the calibration value was not backed up and has been lost, replacing the microcontroller will generally be the simplest solution.

#### Connecting the PICkit 3 Programmer
The **PIC16F630** is programmed using the ICSP (In-Circuit Serial Programming) interface. To do this, connect the six pins of the **PICkit 3** programmer connector to the corresponding microcontroller pins, as shown in the following table:

| PICkit 3 Pin |       Signal      | PIC16F630 Pin  |
| ------------ | ----------------- | -------------- |
| 1            | MCLR / VPP        | 4 – RA3 / MCLR |
| 2            | VDD Target (+5 V) | 1 – VDD        |
| 3            | VSS Ground (GND)  | 14 – VSS       |
| 4            | PGD (ICSPDAT)     | 13 – RA0       |
| 5            |	PGC (ICSPCLK)     | 12 – RA1       |
| 6            | PGM (LVP)         | Not connected  |

Warning: Make sure to follow the pinout carefully and avoid reversing any connections. Pin 6 (PGM/LVP) of the **PICkit 3** is not used in this setup.

### Building an ICSP Programming Adapter
It is possible to build a small adapter that allows the **PICkit 3** programmer to be connected directly to the microcontroller, without having to open the main adapter enclosure.

<p align="center">
<img src="Pictures/Pickit Adapter.jpg" width="400px"/>
</p>

* **You will need the following components**
  * The female end of the Super Famicom controller extension cable, which was set aside during the previous assembly step.
  * A 1 × 6 male pin header.
  * A small ABS enclosure similar to the one used for the main adapter (40 × 20 × 11 mm).
  
Start by soldering the six wires of the female Super Famicom connector to the six pins of the pin header, following the wiring corresponding to the **PICkit 3** ICSP connections.

One end of the enclosure must be slightly notched to allow the pin header to pass through. The pin header should be mounted flat, with its pins accessible from the outside of the enclosure so that they can be connected to the **PICkit 3** programmer.

Once the wiring is complete and has been checked, position the assembly inside the enclosure and secure it using hot glue. Make sure that the male connector remains properly aligned and easily accessible.

You will now have a small intermediate adapter that plugs into the male Super Famicom connector of the main adapter. Simply connect the six pin header contacts to the **PICkit 3** ICSP connector to program or reprogram the microcontroller without opening the enclosure.

#### Programming Adapter Pinout
The wires from the female Super Famicom connector must be soldered to the 1 × 6 pin header according to the following table:

| PICkit 3 Pin |       Signal      | Female SFC Connector Pin |
| ------------ | ----------------- | ------------------------ |
| 1            | MCLR / VPP        | 4 – Serial Data          |
| 2            | VDD Target (+5 V) | 1 – +5 V                 |
| 3            | VSS Ground (GND)  | 7 – GND                  |
| 4            | PGD (ICSPDAT)     | 2 – Clock                |
| 5            |	PGC (ICSPCLK)     | 3 – Latch                |
| 6            | PGM (LVP)         | Not connected            |

#### Connector Orientation
To make the connector orientation easier to identify, it is recommended to mark pin 1 of the pin header with a small white paint dot on the enclosure, right next to it. This marker will make it easy to identify the correct connector orientation when connecting it to the **PICkit 3** programmer.

&copy; 2017 popolon-fr

