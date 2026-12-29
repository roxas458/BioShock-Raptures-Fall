# Rapture’s Fall · King Street

**0.4.0-S2.4 Alpha · Survival for 1–4 players · Windows x64**

[Russian guide](README.md) · [Credits and licences](THIRD_PARTY.md)

March 1959. The line to headquarters has gone dead. Your shift at the Orpheus has forty tenants to account for and a boat to catch. Someone at the Evening Courier has already printed their names in the obituaries.

![The St. Helen outpatient entrance](docs/screens/S1-Clinic.png)

## Your first shift

1. Extract the entire archive to a fresh folder. Keep **RapturesFall.exe** and **RapturesFall.pck** together. Start the EXE for Vulkan or use **Compatibility.bat** for OpenGL.
2. New profiles start in English. Change the UI and captions independently under **Settings → Language and subtitles**. Older profiles with two Russian defaults start in English. Mixed language settings and all choices made in S2.1 are preserved. Nina Hall's recordings are in Russian. Signs in the city are in English.
3. Choose **New game** for solo play or **Host game** for a group. Choose three, six, ten or endless waves, a difficulty level and friendly fire. Select **Start shift**.
4. You can explore the district before the first attack. The bench on the hotel balcony sells weapons, ammunition and upgrades for cash. Spend ADAM at the gene station.
5. Press **G** to signal readiness. Everyone must be ready for the first wave. Later preparation periods last 62 seconds unless the entire squad is ready sooner.
6. In a finite shift, reach the green lights at Pier 9 within three minutes of the final wave. All survivors must stay on the platform together for three seconds.

## S2.4 · Officers and controls

Choose **Character selection** before a new shift. The host gives you an available officer if your first choice is taken. Returning players keep their previous seat if it is still available. Loading a save restores the host’s officer.

Open **Esc → Settings → Controls → Key bindings**. Use left and right to browse groups. Press Enter on an action, then a key or mouse button. An occupied binding swaps with yours. Esc cancels capture. Confirm the reset twice to restore defaults.

Raiders approach from cover, checking all squad members before they enter the district. Light from the water moves across floors near the windows.

## Frame pacing and co-op movement

Everyone in the party should use **S2.4**. The update preserves your video settings. If you previously used 50%, set **Esc → Settings → Graphics → 3D resolution scale** to **100%** to try native resolution. The game keeps your chosen shadows, reflections and anti-aliasing.

Guests can start walking while their input is in transit. The host still verifies movement, combat and purchases. The camera smooths travel between physics updates while mouse aim stays immediate.

To record a hitch, play for 15 seconds, stay in the Esc menu for 5 seconds, resume and press **F10**. Paste `%APPDATA%\Godot\app_userdata\BioShock - Rapture's Fall\FrameReport.txt` into File Explorer. Each PC keeps its own report. Pressing F10 replaces the file. Nothing is sent automatically.

**Gameplay** and **Esc** list separate frame times. **p95** is the time within which 95% of frames completed. **max** is the longest pause. A guest's report also includes host round-trip time and intervals between complete world updates.

## S2.2 · Table for Four

Look for **LYRE CLUB**. Press **E** at the player piano to play a waltz once during preparation and once per wave. Its opening ten seconds draw some raiders within 25 metres toward the stage. Anyone you wound or who spots you at close range can turn on you.

At the last chord, press **E** at table four to take the dinners. Each officer gets one first aid kit if they have room. Standing officers recover up to 35 health. Or follow **BAR**, find the **KITCHEN** sign and ring the bell to feed the people in hiding. For the rest of the shift you have 22 seconds to reach a fallen officer and five seconds of protection after a rescue or Vita-Chamber return. The first decision binds the entire patrol, even if you play the piano again.

![The Lyre supper club](docs/screens/S2-Lyre.png)

Press **R** to feed individual shells into the shotgun. You can fire as soon as the first shell clicks into place. When you hear a gunner cock his revolver, take cover or land a hit to interrupt him. After six rounds he needs 2.42 seconds to reload.

![Feeding a shell into the shotgun](docs/screens/S2-Shotgun.png)

## Changes in S2.1

Watch for the raised shoulder before a melee strike. Sidestep, move behind a wall or stun the attacker to avoid the blow. The revolver, shotgun and rifle remember one click in the last 95 ms of their firing interval. Switching weapons or reloading cancels it.

## The S2 shift

Hold **F7** during preparation to inspect your officer, walk, aim or reload. Release it to return to first person. Combat restores the normal view automatically. Teammates can see your equipment and animations throughout the shift. S2.2 and S2.3 saves are supported. All peers must use S2.4 for co-op.

- **Bulwark** guards his torso from the front. Aim high or low, flank him, load AP rounds or counter in the 1.16 seconds after a bash.
- **Welder** lowers his mask and primes a blue arc. You have 1.28 seconds to break sight, interrupt him or get over twelve metres away.
- **Orderly** has two doses and needs a clear line to his patient. He can restore 46 health per dose, with a 7.1-second cooldown.

![St. Helen operating lamps](docs/screens/S2-Surgery.png)

All 21 areas have local landmarks. Mechanical activity and directional sound react to outages. Use the ambience slider for machinery and the effects slider for enemy cues.

## During a shift

Open **Esc → Settings → Graphics**. Use the arrow keys or mouse wheel. Screen resolution sets the window size. In fullscreen modes the display stays at desktop resolution and only the 3D scene changes size, keeping the lettering sharp. Render scale applies on top. Choose your display size and 100% for native resolution. Press Enter to keep a display change or Esc to undo it. Changes revert automatically after 15 seconds without confirmation.

The menu also includes an FPS cap, FPS counter, brightness, MSAA, glow, shadows and vertical sync. SSR, SSAO and FXAA require Vulkan. Only solo play pauses.

![Graphics during a shift](docs/screens/S2-4-Graphics.png)

Each officer starts with **two lives**. Press **E** beside a downed teammate within 16 seconds to save their spare. If everyone is down, the rescue window ends immediately. After death, the Vita-Chamber reconstructs the officer in four seconds, with three seconds of protection. Use **E** at a chamber in the clinic, docks or hotel to change the squad checkpoint. The hotel is the default.

The free return is used before the optional extra return from the gene station (36 ADAM). New waves and reconnecting do not refill it. If you have no returns left, your squad can still bring you back by clearing the wave. Losing the whole squad with no returns ends the shift.

![Hotel Vita-Chamber](docs/screens/S2-Vita.png)

## Field notes

- **St. Helen.** After the first wave, retrieve the medical parcel and deliver it to the hotel desk. Look for PHARMACY between the two brass arches. Each guard can now receive up to 35 health and 40 EVE per wave. Using it during preparation spends the dose for the coming fight. The flooded tiles under the leak conduct electricity.
- **Finch’s Winter Garden.** Look behind the Mason laundry or enter from the post office. Use the gramophone beneath the clock, wait for the recording to end, then turn the record over. Two staircases lead to the gallery. You can take turns guarding the live microphone or pay for passage off the books. Read the last page of the journal for a clue.
- **The precinct and printworks.** Open a pressure door west of the pumps or docks. Compare the upstairs record with the letter behind the press before choosing a printing plate.
- **Diving suits.** Yellow means the guardian is peaceful. Pulsing amber is your chance to step back. Staying too close or hitting the guardian starts a fight. Blue marks a brief weak point.
- **AIR POST.** Aim at the left tray for medical supplies, right for ammunition for your current gun. Use **E** to order and to collect. A delivery takes 12 seconds. Shock the panel to cut the remaining time to one second. Excess stock stays on the tray. Each of the nine machines offers one free order to the squad. Once empty, it recharges in 45 seconds. Reorders cost $32. Paid orders stop during a power or trading outage.
- **Defences.** Board a marked entrance, set an electric trap or convert the camera network. The hotel generator restores power. Repair a trading fault at the front desk.

![The Winter Garden clock](docs/screens/S1-Garden.png)

## Playing together

1. Use the same build and LAN, or join the same Radmin VPN network.
2. In **Settings → Co-op** select up to four seats including the host. Choose **Host game → Start shift**.
3. Guests choose **Join game**, enter the host's IPv4 address without a port, and press **Enter**. Use the address shown in Radmin VPN for a virtual LAN. The address 127.0.0.1 points to your own computer.
4. If the host is unreachable, check for a free seat and allow inbound **UDP 24558** for the game on the host's network adapter. Limit access to the other players' addresses.

You can join during combat. Returning players reclaim their equipment if their seat is still available. The session ends when the host leaves.

## Controls

| Input | Action |
| --- | --- |
| WASD, Ctrl, C, Space | Move, sprint, toggle crouch, jump |
| Right click, left click | Switch between guns and plasmids, use the active item |
| Z | Toggle aim. Hold is available in Controls |
| 1–5, F1–F5 | Select a weapon or plasmid |
| Wheel up / down | Next / previous unlocked item in the current mode |
| Hold Shift | Highlight equipment with the pointer, wheel or slot keys. Release to equip |
| Q or middle click, B | Next or previous ammo type. The forge sells special rounds |
| R, F | Reload a weapon or inject EVE in plasmid mode, use a first aid kit |
| E, V | Interact or revive, hack a security panel |
| M or grave accent, left / right | Open the map, turn journal pages |
| H, T | Show hints, replay the latest recording |
| G, Y, X | Ready up, mark danger for eight seconds, treat a teammate |
| J, K, L | Pass reserve ammunition, a kit or EVE to a teammate |
| Hold F7 | Inspect your officer during preparation |
| F8, F9 | Save between waves, quickload a solo shift |
| F10, Esc | Record a performance report, open the menu |

## Save files and verification

A living host or solo player can press **F8** during preparation once explosive hazards have cleared. **Load Game → Continue** resumes a solo shift. **Resume co-op** starts a host session for guests to rejoin. The two saves are survival-04.sav and survival-04-team.sav under %APPDATA%\Godot\app_userdata\BioShock - Rapture's Fall. Earlier campaign saves stay separate.

The project uses Godot 4.7.2. Run **bash tests/verify-survival.sh** from the project directory for local game and network checks, **bash tests/package.sh** with matching export templates for a Windows archive. The tests use separate profiles and local UDP ports 24558 through 24561. They do not measure performance on physical gaming hardware. There is no public matchmaker, relay service or host migration.
