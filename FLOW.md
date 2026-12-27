# DEAD RUSH : ZOMBIE GAME

Naam aur logo SyedTechdevelopers ka hai (27 December 2026). Icon `icon.png`, home screen ka logo `assets/ui/logo.webp`, chalte waqt ki pehli tasveer `splash.png`: teeno usi ek tasveer se bane hain. Purane naam "Zombie Car Game 2" ki save khud mil jati hai. Pehla version saath wale folder `zombie_car_game` mein waise ka waisa hai.

## Kholna
- **Aasan:** `PLAY.bat` par double click. Yeh folder Godot wale folder ke andar hi rehna chahiye. Pehli dafa tasveerein import hoti hain, thora waqt lagta hai.
- **Editor se:** Godot kholein -> **Import** -> is folder ki `project.godot` -> **F5**

## Controls
| Kaam | Keyboard | Phone / mouse |
|---|---|---|
| Gas | W ya Up | GAS |
| Brake / reverse | S ya Down | BRAKE |
| Peeche jhukao (agla pahiya upar) | A ya Left | TILT (baayan) |
| Aage jhukao (pichhla pahiya upar) | D ya Right | TILT (daayan) |
| Jet | Shift | JET |
| Gun | Space | FIRE |
| Pause | Esc | upar daayein button |
| Dobara | R | DRIVE AGAIN |
| Garage mein khareedna | 1 se 6 | card par tap |
| Garage mein gaari badalna | C | oopar gaari ka button |
| Garage se shuru | Enter | DRIVE |

Phone par baayan haath: TILT, TILT, FIRE, JET. Daayan haath: BRAKE, GAS.

TILT zameen par wheelie karata hai, hawa mein flip, aur ulti gaari ko seedha karta hai. Koi button na dabayein to gaari hawa mein khud utrai ke hisab se seedhi rehti hai.

## Qaide
- Fuel khatam: engine band, gaari apne zor par lurhakti rehti hai. Jab poori tarah ruk jaye (zara bhi na hile) us ke 2 second baad nateeja. Khali tanki par bhi checkpoint ke gate tak lurhak jaye to checkpoint mil jata hai. Fuel khatam ho to brake sirf rokti hai, gaari peeche nahi jati.
- Gaari ruk jaye: screen par kuch nahi aata, 5 second baad nateeja khud aa jata hai.
- Gaari ulat jaye: 4 second. TILT ke button chamakte hain, un se gaari seedhi ho jati hai.
- 5 level, har level 5000 meter, checkpoint 1250, 2500 aur 3750 par. Har checkpoint par fuel station hai: gaari khud pump tak jati hai, tanki, goli, jet aur marammat poori hoti hai, paisa mil jata hai aur garage khulta hai. Garage har station par alag hai. Agla run usi station se shuru hota hai.
- **Paisa faasle se:** Level 1 ke shuru mein 20 meter = 20 dollar. Har checkpoint aur har level par ek meter ke dollar barhte hain (garage mein har checkpoint par likha hai). Top speed, wheelie, saaf landing, flip, zombie, boss aur checkpoint ka inaam bhi usi hisab se barhta hai. Hawa mein koi sikka nahi.
- **Qeemat:** Level 1 ke hisse 100 se 10,000 dollar, Level 2: 10,000 se 20,000, Level 3: 20,000 se 40,000, Level 4: 40,000 se 70,000, Level 5: 70,000 se 160,000. Ek poora hissa (teeno darje) taqreeban 5 match mein. Badalna ho to har level ki file mein `price` aur `pay`.
- Level ka safe zone pohanchne par agli gaari aur agla level khulta hai. LEVELS ki screen se koi bhi khula level chunein. LEVEL 6: COMING SOON.
- Pause mein EFFECTS: LOW karne se halke phone par game tez chalti hai.

## Ads (sirf Android app, `scripts/ads.gd`)
| Kahan | Kaun sa ad |
|---|---|
| Home screen, oopar daayen | Banner |
| App khulna, ya 30 second se zyada bahar reh kar wapas aana | App open, loading screen par |
| Match khatam, nateeje se pehle | Interstitial (do ke darmiyan kam se kam 60 second) |
| Checkpoint, garage khulne se pehle | Interstitial |
| Nateeja, daayen taraf | Native ad |
| Nateeja, DOUBLE MONEY | Rewarded interstitial, khiladi khud dabaye |
| Garage, FREE CASH | Rewarded, 3 minute mein ek dafa |

- Pehle 2 match bagair poori screen ke ads ke. Chalte match mein koi ad nahi.
- **START ya DRIVE dabate hi ad mat lagana:** Google Play match ke shuru mein poori screen ka ad mana karta hai. Is liye ad match ke khatam hone par aata hai.
- Net na ho ya Google ke paas ad na ho to game ruke bagair chalti rehti hai.
- **Apne ads par khud click mat karna:** AdMob account band ho sakta hai.
- PC par jaanch: `MOCK_ADS=1` ke sath chalayein.

## 5 level
| Level | Gaari | Garage 1 | Garage 2 | Garage 3 | Garage 4 | Aakhir |
|---|---|---|---|---|---|---|
| 1 HIGHWAY OF THE DEAD | OLD RUSTY (phir IRON HOUND) | SCRAP KIT | STREET KIT | METRO KIT | AIRBASE KIT | SAFE ZONE |
| 2 DEAD SEA | IRON HOUND | SHIPWRECK KIT | CARGO KIT | STEAM KIT | SUBMARINE KIT | NAVY SHIP |
| 3 JUNGLE OF BONES | ROAD KING, 6 pahiyon ka truck | LOGGER KIT | SWAMP KIT | TEMPLE KIT | VOLCANO KIT | SKULL FORT |
| 4 NEON CITY | NIGHT VIPER, tez sports car | CHROME KIT | CARNIVAL KIT | VOLT KIT | NEON KIT | NEON TOWER |
| 5 DOOMSDAY | WAR TITAN, 8 pahiyon ka fauji truck | WAR KIT | NUCLEAR KIT | ROCKET KIT | TITAN KIT | LAST SHELTER |

## Garage aur upgrades
Har garage sirf apni kit bechta hai: 6 hisse, har hisse ke 3 darje. 5 level x 4 garage x 6 hisse x 3 darje = 360 hisse, har ek ki apni tasveer.

- Garage mein RANGE ki patti batati hai ke is haal mein gaari kitne meter jayegi. Sab kuch MAX = patti hari, gaari agle checkpoint tak pohanchti hai. Engine ya tanki ka ek darja bhi kam ho to raaste mein petrol khatam ho sakta hai.
- Aage ka raasta zyada petrol peeta hai (`BURN`), is liye purani kit agle hisse mein aadhe raaste tak hi jati hai.
- **Checkpoint par purana samaan utar jata hai.** Station par gaari khaali ho kar garage mein jati hai aur wahan ki apni kit lagani parti hai. Har garage apna samaan yaad rakhta hai: START se dobara chalein to SCRAP KIT wahin lagi milegi.
- Purana save chalta rahega: purane hisse garage garage mein bant jate hain.

## Raasta: 44 ilaqe, koi do ek jaise nahi
| Level | Ilaqe |
|---|---|
| 1 | Dust Highway, Cargo Plane Crash, Ghost Mine, Flooded City, Cargo Docks, Warehouse 47, Metro Tunnel, Secret Lab, Military Airbase, Frozen Mountain, Burning Wasteland |
| 2 | Shipwreck Beach, Container Maze, The Mega Ship, Engine Hold, Black Oil Rig, Deep Sea Base, Submarine Pen, Pirate Cove, Storm Navy Pier |
| 3 | Overgrown Road, Blood Sawmill, Toxic Swamp, Broken Dam, Lost Temple, Crystal Cave, Chopper Grave, Volcano Foot |
| 4 | Dead Suburb, Zombie Fun Park, Mega Mall, Dead Stadium, Sky Bridge, Glass Rooftops, Dead Hospital, Neon Strip |
| 5 | Train Graveyard, Burning Refinery, Nuclear Plant, Trench War, Missile Silo, Reactor Core, Rocket Base, Doom Crater |

Zombies: Pehle 39 sirf Level 1 mein, naye 30 Level 2 se 5 mein mila kar. Har level mein 6 boss.

## Kaunsi file kya karti hai (scripts folder)
- `game.gd` paisa, qeemat, upgrades ki taqat, save. **Balance yahan se badlein**
- `main.gd` menu, run ka flow, qaide, inaam, gun, camera, mahaul
- `car.gd` gaari ki physics: spring, pahiye, wazan, nuqsaan. Upar wale numbers: `GRAVITY`, `SPRING`, `DAMP`
- `level1.gd` ... `level5.gd` har level ka sab kuch ek jagah: ilaqe, raasta, ramps, khaai, kamre, boss, garage ke naam, qeemat (`price`), har meter ke dollar (`pay`), petrol (`burn`). **Level yahan badlein**
- `levels.gd` levels ki list      - `areas.gd` ilaqon ka hisab
- `terrain.gd` zameen, ramps, khaai aur pul, surang, andar wali jagahein
- `horde.gd` zombies, un ki taqat, boss, ragdoll
- `road.gd` dabbe, drum, petrol, board, gate, fuel station      - `water.gd` paani      - `fx.gd` aag, dhuan, khoon, dhamaka
- `menu.gd` home screen (logo, buttons, safar ki patti) aur settings. Peeche ke manzar: `main.gd`, `SHOTS`      - `dialog.gd` mitane ka sawal      - `burn.gd` gaari ki aag aur dhuan
- `hud.gd` run ki screen aur nateeja      - `garage.gd` garage      - `ui.gd` UI ka naap (faasle, buttons)
- `sfx.gd` awazein      - `ads.gd` ads      - `background.gd` aasman, peeche ka manzar, barish, barf, bijli      - `art.gd`, `car_art.gd`, `zeds.gd` (Level 1), `zeds2.gd` (naye 30) tasveeron ka naqsha
