# Wii Controllers

*Pair a Wii Remote, Nunchuk, Classic Controller, or Wii U Pro Controller over Bluetooth and map it like any other pad.*

![The Pair a Controller dialog scanning for a Wii controller](images/wii-pair.png)

The Windows pairing wizard can't pair a Wii controller on its own. The controller's Bluetooth PIN is six raw bytes, not a typed string, and the right bytes depend on which sync button you press. PadForge runs the whole handshake with a Win32 Bluetooth flow, so you pair from inside the app.

---

## Pairing a Wii controller

1. Open the [[Devices]] page.
2. Click **Pair**, next to **Refresh**. The **Pair a Controller** dialog opens.
3. Leave **Controller Family** on **Nintendo Wii** (the only entry today).
4. Press the red **SYNC** button under the battery cover on the back of the controller.
5. The controller appears in the found-controllers list while the progress ring spins. Select it and click **Pair**.
6. On success, **Cancel** becomes **Done**. Click it to close.

Pressing SYNC bonds the controller. You pair once, and it reconnects on any button press afterward.

### Temporary pairing

Check **Temporary Pairing (Hold 1 and 2)** before you scan, then hold the **1** and **2** buttons instead of pressing SYNC. This pairs for the current session only. It does not bond the controller, so you re-pair the next time.

---

## Supported controllers

PadForge reads all four forms through SDL's `hidapi_wii` driver. Each maps as a normal pad on the [[Mappings|Button and Axis Mappings]] tab.

| Controller | Layout |
|---|---|
| **Wii Remote** / **Wii Remote Plus** | 11 buttons on the MISC slots (the remote has no face buttons): A, B, 1, 2, +, -, Home, and the four D-Pad directions. |
| **Wii Remote + Nunchuk** | The same 11 MISC buttons, plus the Nunchuk stick on Left X/Y, the C button on Left Shoulder, and the Z button on Left Trigger. |
| **Classic Controller** | Standard gamepad layout. |
| **Wii U Pro Controller** | Standard gamepad layout. |

Attach or detach a Nunchuk while the remote stays connected and PadForge re-identifies the controller without a restart.

---

## Motion

The Wii Remote's accelerometer and the Wii Motion Plus gyro flow through the same sensor pipeline as any other motion pad. Gyro-to-mouse, gyro-to-stick, and motion mapping all work. See [[Gyro]] for calibration, sensitivity, and the engage controls.

---

## IR pointer

The Wii Remote's IR camera can drive an on-screen pointer. Point the remote at the screen and the camera tracks the sensor bar. Two mapping sources appear in the picker for a Wii Remote: **IR Pointer X** and **IR Pointer Y**. They only show up when the assigned device is a Wii Remote.

Map them to the right stick to aim, or to mouse motion to point the cursor at the screen.

A **Pointer** tab appears when the assigned device has an IR camera. It holds:

- **Sensor Bar Position**: **Centered**, **Above the Screen**, or **Below the Screen**. Set this to where your sensor bar actually sits so the pointer lines up.
- **Vertical Offset**: shifts the pointer up or down to compensate for the bar's height.
- **Smoothing**: steadies the pointer against camera jitter.

Each IR Pointer source row also has a **Sensitivity** dial, from 0.1 to 5.0.

![The Pointer tab with sensor-bar position, vertical offset, smoothing, and per-source sensitivity](images/pad-pointer.png)

---

## Balance Board

The Wii Balance Board pairs the same way as any other Wii controller and exposes three sources:

- **Balance Total Weight**: the weight on the board, in kilograms.
- **Balance Lean X**: the left-right weight shift, as a ratio. No calibration needed.
- **Balance Lean Y**: the front-back weight shift, as a ratio. No calibration needed.

The board's factory calibration is read automatically, so lean maps cleanly without setup. The weight zero-point (tare) is not adjustable in the app yet, so **Balance Total Weight** reads without a tare offset.

![Balance Board sources in the mapping picker](images/wii-balance-sources.png)

---

## Speaker

A Wii Remote can play macro sounds through its built-in speaker. The speaker is low-rate audio, so it handles beeps and short cues rather than music. It appears on the [[Audio]] tab like other speaker-capable controllers.

---

## Joy-Con IR brightness

The right Joy-Con's IR camera reports a single brightness value, exposed as a source called **IR Brightness**. Cover the sensor and it reads bright. Uncover it and it reads dark. Only the standalone right Joy-Con has it. The left Joy-Con and the combined pair do not.

Map it three ways:

- To a button, using the row's threshold, so covering the sensor counts as a press.
- To a trigger, for an analog value.
- To a stick axis.

![IR Brightness source in the mapping picker](images/joycon-ir-source.png)

---

## Joy-Con 2 optical mouse

A Nintendo Switch 2 Joy-Con has an optical mouse sensor on its face. Slide it across a surface and it drives two sources, **Mouse Motion X** and **Mouse Motion Y**. Either side of the pair works.

Map them to:

- A stick, for mouse-look.
- A button, using the row's **Invert** direction, the **Half-axis** and **Either-direction** options, and a threshold.
- Horizontal or vertical scroll.

Each Mouse Motion row has a **Sensitivity** dial. This needs PadForge's bundled controller library build that exposes the sensor.

![Mouse Motion sources in the mapping picker](images/joycon2-mouse-sources.png)

---

## Requirements

- A Bluetooth radio. The Wii controller connects over Bluetooth, so the PC needs a working adapter.
- PadForge runs elevated. The Windows Bluetooth stack writes the link key itself, so nothing touches the registry.

---

## Related pages

- [[Devices]]: the Pair button and the paired controller's device card.
- [[Gyro]]: tune the Wii Remote's motion sensors.
- [[Driver Management]]: HIDMaestro and HidHide driver setup.
