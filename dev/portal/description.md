# Mobile Factory Train Suite

![Three trains with all 19 wagons at work](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/trains.jpg)

> **Developer transparency note:** This mod is an **experimental work in progress** and an exploration of AI-assisted game development. Its code, configuration and wagon graphics were made with AI tools, under the supervision and design direction of a human software developer. Expect further changes, balancing and updates.

---

## 🚂 What is Mobile Factory Train Suite?

The mod turns trains from a way to move items into factories on rails. It adds **19 wagons with working machines inside**. A train can smelt, craft, refine oil, process uranium, do research, make its own power and defend itself while it is on its way. When it stops, it can also mine ore, pump oil and build.

All wagons of a train work together:

* **Items:** machines take ingredients from the cargo wagons of the train and put their products back there.
* **Fluids:** machines that need fluids use the fluid wagons of the train.
* **Power:** the whole train is one electric network. One generator wagon can supply every machine in it.
* **Circuit network:** the machines of the train share one circuit network, which also carries the contents of every wagon.

### 🏁 Your first factory train

1. Couple a locomotive, a tender, a power plant wagon, an assembler wagon and a cargo wagon.
2. Put fuel into the tender. It fuels the locomotive and the power plant.
3. Click the assembler wagon and choose a recipe. Smelting wagons need a recipe too.
4. Put the ingredients into the cargo wagon. The products will appear there as well.

Each wagon is unlocked by research and crafted from an ordinary wagon and the machine that goes into it.

---

## 🚃 The wagons

### ⚡ Fuel and power

#### Tender wagon

Carries fuel and hands it out to the locomotives, burner smelting wagons and power plant wagons of its train. Its open bins show which fuel it has and how much is left.

![Tender wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/tender-wagon.jpg)

#### Power plant wagon

Burns ordinary fuel and gives the train up to 1 MW.

![Power plant wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/power-plant-wagon.jpg)

#### Nuclear reactor wagon

Gives 10 MW from uranium fuel cells, without water. Each reactor wagon coupled directly to it adds another 100%. It heats up under load, and above 900 °C it explodes if it is destroyed.

![Nuclear reactor wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/reactor-wagon.jpg)

#### Accumulator wagon

Stores 100 MJ for the train. Next to an electric pole it charges from your grid and can also give power back to it.

![Accumulator wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/accumulator-wagon.jpg)

### 🏭 Production

#### Burner smelting wagon

Smelts ore on the move with solid fuel.

![Burner smelting wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/burner-wagon.jpg)

#### Electric smelting wagon

Smelts with the power of the train and has module slots.

![Electric smelting wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/furnace-wagon.jpg)

#### Assembler wagons 1, 2 and 3

Craft items on the move, with the matching assembling machine inside. Assembler wagons 2 and 3 also take modules and use fluids.

![Assembler wagon 1](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/assembler-wagon-1.jpg)

![Assembler wagon 2](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/assembler-wagon-2.jpg)

![Assembler wagon 3](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/assembler-wagon.jpg)

#### Refinery wagon

Processes oil, with crude oil and products in the fluid wagons of the train.

![Refinery wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/refinery-wagon.jpg)

#### Chemical wagon

Runs chemical recipes with fluids from the fluid wagons and items from the cargo wagons.

![Chemical wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/chemical-wagon.jpg)

#### Centrifuge wagon

Processes uranium with the cargo of the train.

![Centrifuge wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/centrifuge-wagon.jpg)

#### Beacon wagon

Sends the effects of its modules to every machine in the train that beacons can affect, however long the train is. Buildings beside the track are not affected.

![Beacon wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/beacon-wagon.jpg)

### ⛏️ Resources

#### Mining wagon

Mines the ore under and around it and passes it on to the cargo wagons.

![Mining wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/mining-wagon.jpg)

#### Pumpjack wagon

Pumps crude oil into the fluid wagons of the train.

![Pumpjack wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/pumpjack-wagon.jpg)

Both work only while the train stands on level track on the ground, not on ramps or elevated rails.

### 🔬 Research, building and defense

#### Lab wagon

Does research on the move with science packs from the cargo wagons of the train.

![Lab wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/lab-wagon.jpg)

#### Roboport wagon

While the train stands, its robots build, repair and deconstruct within 25 tiles, using materials from the train. Logistic robots bring goods from the train to requester and buffer chests, and empty active provider chests. It does not join your logistic networks.

![Roboport wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/roboport-wagon.jpg)

#### Defense wagon

Has a laser turret that shoots at enemies on the way. It needs power from the train.

![Defense wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/defense-wagon.jpg)

#### Radar wagon

Scans the area around the train as it travels.

![Radar wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/99955e73342bbcb04980627f05a7034d78332729/dev/portal/images/radar-wagon.jpg)

---
## 🎬 Made to be watched

Every wagon has its own graphics. Drills turn, pumpjacks nod, robot arms and pistons move, furnaces glow, chimneys smoke, and the ore, fuel and fluids on board are visible in their own colours. The wagons also stay animated on ramps and elevated rails.

---

## 📋 Requirements and compatibility

* Factorio **2.1.28** or newer.
* The mod **Mobile Factory Train Suite: Graphics**. The game downloads it together with this mod.
* Space Age is not required, but the mod works with it.
* **Elevated Rails** and **Quality** are optional. With Quality, better wagons have more health and cargo space, and the machines inside them improve as well.
* Languages: English and Polish.

**Updating from 1.0.1:** your saves will load, but the machines inside the wagons start empty. Set their recipes, modules and fuel again. The old assembler wagon is now called assembler wagon 3.

---

## 💡 The idea behind the mod

The mod began with a wish to take Factorio's trains a step further and bring a **moving factory** into the game, a base that goes on expeditions.

The goal is a train that looks after itself. It can go deep into hostile territory, process materials on the rails, do research on the way and make its own power, so you don't need a sprawling static base for every single step of production.

---

## 🛠️ Join the experiment

The project is still changing, so feedback, bug reports and balance suggestions are very welcome. Please post them in the **Discussion** tab here on the mod portal.

*Happy training!*
