# Mobile Factory Train Suite

![Three trains with all 19 wagons at work](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/trains.jpg)

> **Developer transparency note:** This mod is an **experimental work in progress** and an exploration of AI-assisted game development. Its code, configuration and wagon graphics were made with AI tools, under the supervision and design direction of a human software developer. Expect further changes, balancing and updates.

---

## 🚂 What is Mobile Factory Train Suite?

The mod turns trains from a way to move items into factories on rails. It adds **19 wagons with working machines inside**. A train can smelt, craft, refine oil, process uranium, do research, make its own power and defend itself while it is on its way. When it stops, it can also mine ore, pump oil and build.

All wagons of a train work together:

* **Items:** machines take ingredients from the cargo wagons of the train and put their products back there.
* **Fluids:** machines that need fluids use the fluid wagons of the train.
* **Power:** the whole train is one electric network. One generator wagon can supply every machine in it.
* **Circuit network:** the machines of the train share one circuit network, which also carries the contents of every wagon.
* **Outside connections:** while the train stands, its accumulators can trade power with electric poles beside the track. A radar wagon can link the signals of its train with other radars on the channel that you pick.

### 🏁 Your first factory train

1. Couple a locomotive, a tender, a power plant wagon, an assembler wagon and a cargo wagon.
2. Put fuel into the tender. It fuels the locomotive and the power plant.
3. Click the assembler wagon and choose a recipe. Smelting wagons need a recipe too.
4. Put the ingredients into the cargo wagon. The products will appear there as well.

Each wagon is unlocked by research and crafted from an ordinary wagon and the machine that goes into it.

---

## 🚃 The wagons

### ⚡ Fuel and power

* **Tender wagon:** carries fuel and hands it out to the locomotives, burner smelting wagons and power plant wagons of its train. Its open bins show which fuel it has and how much is left.
* **Power plant wagon:** burns ordinary fuel and gives the train up to 1 MW.
* **Nuclear reactor wagon:** gives 10 MW from uranium fuel cells, without water, and heats the train on Aquilo. Each reactor wagon coupled directly to it adds another 100%. It heats up under load, and above 900 °C it explodes if it is destroyed.
* **Accumulator wagon:** stores 100 MJ for the train. While the train stands next to an electric pole it charges from your grid and can also give power back to it.

### 🏭 Production

* **Burner smelting wagon:** smelts ore on the move with solid fuel.
* **Electric smelting wagon:** smelts with the power of the train and has module slots.
* **Assembler wagons 1, 2 and 3:** craft items on the move, with the matching assembling machine inside. Assembler wagons 2 and 3 also take modules and use fluids.
* **Refinery wagon:** processes oil, with crude oil and products in the fluid wagons of the train.
* **Chemical wagon:** runs chemical recipes with fluids from the fluid wagons and items from the cargo wagons.
* **Centrifuge wagon:** processes uranium with the cargo of the train.
* **Beacon wagon:** sends the effects of its modules to every machine in the train that beacons can affect, however long the train is. Buildings beside the track are not affected.

### ⛏️ Resources

* **Mining wagon:** mines the ore under and around it and passes it on to the cargo wagons. Uranium needs sulfuric acid, which it takes from the fluid wagons of the train.
* **Pumpjack wagon:** pumps crude oil into the fluid wagons of the train.

Both work only while the train stands on level track on the ground, not on ramps or elevated rails.

### 🔬 Research, building and defense

* **Lab wagon:** does research on the move with science packs from the cargo wagons of the train.
* **Roboport wagon:** while the train stands, its robots build, repair and deconstruct within 25 tiles, using materials from the train. Logistic robots bring goods from the train to requester and buffer chests, and empty active provider chests. It does not join your logistic networks.
* **Defense wagon:** has a laser turret that shoots at enemies on the way. It needs power from the train.
* **Radar wagon:** scans the area around the train as it travels.

---

## ❄️ Trains freeze on Aquilo

With the mod **[Mobile Factory Train Suite: Frost Graphics](https://mods.factorio.com/mod/mobile-factory-trains-frost-graphics)** trains need heat on Aquilo, by the same rules as buildings. This is for all trains there, also those without a wagon of this mod.

* **Heat from fuel:** locomotives heat their train and burn more fuel for it. Reactor wagons do this in their place as long as they have fuel.
* **Heat from outside:** a train that stands also takes heat from heat pipes, reactors and heating towers beside it.
* **Without heat:** frozen wagons do not work, but can be pulled. Accumulator wagons go on. A train whose locomotives are all frozen slows down until it stands. Put fuel into it, and it thaws.

You can switch this off in the mod settings.

![A train with frost on its wagons](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/c495a39b880432294194391cd1a951de62deee2b/dev/portal/frost-graphics/images/train.jpg)

---

## 🧩 Add-ons

* **[Space Age](https://mods.factorio.com/mod/mobile-factory-trains-space-age):** ten more wagons with the machines of Space Age, from the foundry to the fusion reactor.
* **[Recycler](https://mods.factorio.com/mod/mobile-factory-trains-recycler):** a wagon that recycles on the move.

---

## 🎬 Made to be watched

Every wagon has its own graphics. Drills turn, pumpjacks nod, robot arms and pistons move, furnaces glow, chimneys smoke, and the ore, fuel and fluids on board are visible in their own colours. The wagons also stay animated on ramps and elevated rails.

Factoriopedia shows every wagon at work, with the data of its machine. Rails, trains and wagons have their own tab in the crafting menu.

---

## 📋 Requirements and compatibility

* Factorio **2.1.28** or newer.
* The mod **Mobile Factory Train Suite: Graphics**. The game downloads it together with this mod.
* Space Age is not required, but the mod works with it.
* **Mobile Factory Train Suite: Frost Graphics** is optional. Trains freeze on Aquilo only with it.
* **Elevated Rails** and **Quality** are optional. With Quality, better wagons have more health and cargo space, and the machines inside them improve as well.
* Languages: English and Polish.

**Updating from 1.0.1:** your saves will load, but the machines inside the wagons start empty. Set their recipes, modules and fuel again. The defense and radar wagons no longer have cargo space, so take your items out of them before you update, or they are lost. The old assembler wagon is now called assembler wagon 3.

---

## 💡 The idea behind the mod

The mod began with a wish to take Factorio's trains a step further and bring a **moving factory** into the game, a base that goes on expeditions.

The goal is a train that looks after itself. It can go deep into hostile territory, process materials on the rails, do research on the way and make its own power, so you don't need a sprawling static base for every single step of production.

---

## 🙏 Thanks

* [poproma](https://mods.factorio.com/user/poproma) suggested the **nuclear reactor wagon** and **assembler wagons 1 and 2**, which joined assembler wagon 3.

---

## 🛠️ Join the experiment

The project is still changing, so feedback, bug reports and balance suggestions are very welcome. Please post them in the **Discussion** tab here on the mod portal.

*Happy training!*

---

## 📷 Gallery

**Tender wagon**

![Tender wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/tender-wagon.jpg)

**Power plant wagon**

![Power plant wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/power-plant-wagon.jpg)

**Nuclear reactor wagon**

![Nuclear reactor wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/reactor-wagon.jpg)

**Accumulator wagon**

![Accumulator wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/accumulator-wagon.jpg)

**Burner smelting wagon**

![Burner smelting wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/burner-wagon.jpg)

**Electric smelting wagon**

![Electric smelting wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/furnace-wagon.jpg)

**Assembler wagon 1**

![Assembler wagon 1](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/assembler-wagon-1.jpg)

**Assembler wagon 2**

![Assembler wagon 2](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/assembler-wagon-2.jpg)

**Assembler wagon 3**

![Assembler wagon 3](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/assembler-wagon.jpg)

**Refinery wagon**

![Refinery wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/refinery-wagon.jpg)

**Chemical wagon**

![Chemical wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/chemical-wagon.jpg)

**Centrifuge wagon**

![Centrifuge wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/centrifuge-wagon.jpg)

**Beacon wagon**

![Beacon wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/beacon-wagon.jpg)

**Mining wagon**

![Mining wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/mining-wagon.jpg)

**Pumpjack wagon**

![Pumpjack wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/pumpjack-wagon.jpg)

**Lab wagon**

![Lab wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/lab-wagon.jpg)

**Roboport wagon**

![Roboport wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/roboport-wagon.jpg)

**Defense wagon**

![Defense wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/defense-wagon.jpg)

**Radar wagon**

![Radar wagon](https://raw.githubusercontent.com/wampirat/mobile-factory-trains/8908d0c615e01373d39ba4f012cb0d490fb1ffba/dev/portal/images/radar-wagon.jpg)
