import Foundation

/// A headed group of subjects on the Photos home screen.
nonisolated struct PhotoCategory: Identifiable, Hashable, Sendable {
    let title: String
    /// Alphabetical by name.
    let subjects: [Subject]

    init(title: String, subjects: [Subject]) {
        self.title = title
        self.subjects = subjects.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var id: String { title }

    /// This category narrowed to what a search query matches, or nil if nothing does. A query that matches the
    /// category's own title ("dino") keeps every subject; a blank query keeps everything.
    func filtered(by query: String) -> PhotoCategory? {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, !title.localizedStandardContains(query) else { return self }
        let matches = subjects.filter { $0.matches(query) }
        return matches.isEmpty ? nil : PhotoCategory(title: title, subjects: matches)
    }

    static let animals = PhotoCategory(title: "Animals", subjects: [
        Subject(
            name: "Gorilla", articles: ["Gorilla", "Mountain gorilla", "Western gorilla"], keywords: ["gorilla", "silverback"],
            funFacts: [
                "Gorillas share about 98% of their DNA with humans.",
                "A gorilla family is called a troop, and the biggest male, the silverback, leads it.",
                "Every evening gorillas build a fresh nest of leaves to sleep in.",
            ]
        ),
        Subject(
            name: "Lion", articles: ["Lion", "Asiatic lion"], keywords: ["lion", "panthera leo"],
            funFacts: [
                "Lions are the only big cats that live in groups, called prides.",
                "A lion's roar can be heard from about 8 kilometers (5 miles) away.",
                "Lions sleep up to 20 hours a day.",
            ]
        ),
        Subject(
            name: "Tiger", articles: ["Tiger", "Bengal tiger", "Siberian tiger"],
            funFacts: [
                "No two tigers have the same stripes. Each pattern is one of a kind.",
                "Tigers are the biggest cats in the world.",
                "Unlike most cats, tigers love to swim.",
            ]
        ),
        Subject(
            name: "Hippo", articles: ["Hippopotamus"],
            funFacts: [
                "A hippo can hold its breath for about five minutes underwater.",
                "Hippos can't really swim. They walk and bounce along the river bottom.",
                "Hippos make a reddish oily coating on their skin that works like sunscreen.",
            ]
        ),
        Subject(
            name: "Rhino", articles: ["Rhinoceros", "White rhinoceros", "Black rhinoceros"],
            funFacts: [
                "A rhino's horn is made of keratin, just like your fingernails.",
                "Rhinos can run up to about 50 kilometers per hour (30 mph).",
                "A group of rhinos is called a crash.",
            ]
        ),
        Subject(
            name: "Elephant", articles: ["Elephant", "African bush elephant", "Asian elephant"],
            funFacts: [
                "Elephants are the largest animals that live on land.",
                "An elephant's trunk has tens of thousands of muscles.",
                "Elephants can recognize themselves in a mirror.",
            ]
        ),
        Subject(
            name: "Giraffe", articles: ["Giraffe"],
            funFacts: [
                "Giraffes are the tallest animals in the world, up to about 5.5 meters (18 feet) high.",
                "A giraffe's tongue is about 45 centimeters (18 inches) long and dark purple.",
                "Every giraffe has its own unique pattern of spots.",
            ]
        ),
        Subject(
            name: "Zebra", articles: ["Zebra", "Plains zebra"],
            funFacts: [
                "No two zebras have the same stripes.",
                "A baby zebra can stand up within minutes of being born.",
                "A group of zebras is called a dazzle.",
            ]
        ),
        Subject(
            name: "Cheetah", articles: ["Cheetah"],
            funFacts: [
                "Cheetahs are the fastest land animals, sprinting up to about 100 kilometers per hour (60 mph).",
                "Cheetahs can't roar. They purr, chirp and meow instead.",
                "Baby cheetahs have a shaggy silver-gray coat on their backs.",
            ]
        ),
        Subject(
            name: "Panda", articles: ["Giant panda"],
            funFacts: [
                "Giant pandas spend up to 12 hours a day eating bamboo.",
                "A newborn panda is tiny, about the size of a stick of butter.",
                "Pandas have a special extra wrist bone that works like a thumb for gripping bamboo.",
            ]
        ),
        Subject(
            name: "Polar Bear", articles: ["Polar bear"], keywords: ["polar bear", "ursus maritimus"],
            funFacts: [
                "A polar bear's skin is black underneath its white-looking fur.",
                "Polar bears are great swimmers and can paddle for long distances.",
                "Polar bears are the largest meat-eating animals on land.",
            ]
        ),
        Subject(
            name: "Penguin", articles: ["Penguin", "Emperor penguin"], keywords: ["penguin", "aptenodytes", "pygoscelis", "spheniscus"],
            funFacts: [
                "Penguins can't fly in the air, but they \"fly\" underwater with their wings.",
                "Emperor penguin dads keep their egg warm on their feet through the Antarctic winter.",
                "Penguins are fast, graceful swimmers.",
            ]
        ),
        Subject(
            name: "Iguana", articles: ["Iguana", "Green iguana"],
            funFacts: [
                "Iguanas can stay underwater for a long time, up to about 30 minutes.",
                "An iguana can drop its tail to escape, and then grow a new one.",
                "Iguanas have a special spot on top of their head that senses light and shadows.",
            ]
        ),
        Subject(
            name: "Kangaroo", articles: ["Kangaroo", "Red kangaroo", "Eastern grey kangaroo"],
            funFacts: [
                "Baby kangaroos are called joeys. A newborn joey is only about the size of a jellybean.",
                "A big kangaroo can leap about 9 meters (30 feet) in a single bound.",
                "Kangaroos can't walk backward.",
            ]
        ),
        Subject(
            name: "Quokka", articles: ["Quokka"],
            funFacts: [
                "Quokkas are called the world's happiest animal because they look like they're smiling.",
                "Quokkas live on islands off the coast of Western Australia, like Rottnest Island.",
                "Quokka mothers carry their babies in a pouch, just like kangaroos.",
            ]
        ),
        Subject(
            name: "X-ray Tetra", articles: ["X-ray tetra"], keywords: ["x-ray tetra", "pristella"],
            funFacts: [
                "An X-ray tetra's skin is see-through, so you can spot its bones inside.",
                "X-ray tetras are tiny, only about 5 centimeters (2 inches) long.",
                "X-ray tetras swim together in groups called schools.",
            ]
        ),
    ])

    /// Dinosaurs are pictured by Commons' curated "life restorations" (artwork) and "models" (photos of life-size
    /// models) categories; the card leads with a hand-picked restoration.
    static let dinosaurs = PhotoCategory(title: "Dinosaurs", subjects: [
        dinosaur(
            "T. rex", article: "Tyrannosaurus", leadFile: "Trexg.jpg", gameFile: "2013-08-27 Biosphäre Potsdam 01.jpg",
            funFacts: [
                "T. rex's biggest teeth were about 30 centimeters (12 inches) long, root and all.",
                "T. rex had a bite strong enough to crush bone.",
                "T. rex lived about 68 to 66 million years ago.",
            ]
        ),
        dinosaur(
            "Triceratops", leadFile: "Triceratops & Torosaurus.jpg", gameFile: "2014-05-26 Tierpark Germendorf 05.jpg",
            funFacts: [
                "Triceratops means \"three-horned face\".",
                "Triceratops grew up to about 9 meters (30 feet) long.",
                "The big bony frill on its head helped protect Triceratops' neck.",
            ]
        ),
        dinosaur(
            "Stegosaurus", leadFile: "Stegosaurus species.jpg", gameFile: "Bałtów Park Jurajski 001.jpg",
            funFacts: [
                "The spikes on a Stegosaurus's tail are called the thagomizer.",
                "Stegosaurus lived about 80 million years before T. rex, so T. rex lived closer to us than to Stegosaurus.",
                "Stegosaurus had a tiny brain for such a big animal.",
            ]
        ),
        dinosaur(
            "Velociraptor", leadFile: "Fred Wierum Velociraptor.png", gameFile: "Central Plaza Mahachai,Samutsakorn,Thailand (32).jpg",
            funFacts: [
                "Velociraptor was only about the size of a turkey.",
                "Unlike in the movies, Velociraptor had feathers.",
                "Velociraptor means \"swift seizer\".",
            ]
        ),
        dinosaur(
            "Brachiosaurus", leadFile: "Brachiosaurus altithorax side profile.png", gameFile: "Brachiosaurus, DinoPark Košice.jpg",
            funFacts: [
                "Brachiosaurus had front legs longer than its back legs, a bit like a giraffe.",
                "Brachiosaurus could nibble treetops more than 9 meters (30 feet) off the ground.",
                "Brachiosaurus means \"arm lizard\".",
            ]
        ),
        dinosaur(
            "Ankylosaurus", leadFile: "Ankylosaurus 2026.jpg", gameFile: "DinoPark Plzeň-Ankylosaurus.jpg",
            funFacts: [
                "Ankylosaurus had a heavy bony club at the end of its tail.",
                "Ankylosaurus was covered in armor plates and spikes.",
                "Ankylosaurus walked on four legs and ate low-growing plants.",
            ]
        ),
        dinosaur(
            "Spinosaurus", leadFile: "Spinosaurus Model (2).png", gameFile: "033 Spinosaurus davant el Museu Blau, pl. Leonardo da Vinci, Fòrum (Barcelona).jpg",
            funFacts: [
                "Spinosaurus may have been the biggest meat-eating dinosaur, more than 12 meters (40 feet) long.",
                "The sail on Spinosaurus's back was made of long bony spines.",
                "Spinosaurus probably hunted fish and was a good swimmer.",
            ]
        ),
        dinosaur(
            "Diplodocus", leadFile: "Diplodocus carnegii (flipped, cropped).jpg", gameFile: "Dino Race - panoramio.jpg",
            funFacts: [
                "Diplodocus was about 25 meters (80 feet) long, much of it neck and tail.",
                "Diplodocus had a long whip-like tail it could crack.",
                "Diplodocus had peg-shaped teeth for raking leaves off branches.",
            ]
        ),
        dinosaur(
            "Parasaurolophus", leadFile: "Parasaurolophus walkeri.png", gameFile: "Dinosaurier 2018 Tolk Schau.jpg",
            funFacts: [
                "The hollow crest on Parasaurolophus's head was up to 1.8 meters (6 feet) long and may have worked like a trumpet.",
                "Parasaurolophus could walk on two legs or on four.",
                "Parasaurolophus was a plant eater that lived in herds.",
            ]
        ),
        dinosaur(
            "Allosaurus", leadFile: "202009 Allosaurus fragilis.png", gameFile: "Allosaurus -.jpg",
            funFacts: [
                "Allosaurus means \"different lizard\".",
                "Allosaurus lived at the same time as Stegosaurus, about 150 million years ago.",
                "Allosaurus had around 70 sharp, curved teeth.",
            ]
        ),
    ])

    static let oceanAnimals = PhotoCategory(title: "Ocean Animals", subjects: [
        Subject(
            name: "Dolphin", articles: ["Dolphin", "Bottlenose dolphin"],
            funFacts: [
                "Dolphins sleep with half of their brain at a time.",
                "Every dolphin has its own signature whistle, a bit like a name.",
                "Dolphins find food by sending out clicks and listening to the echoes.",
            ]
        ),
        Subject(
            name: "Whale", articles: ["Whale", "Humpback whale", "Blue whale"],
            funFacts: [
                "The blue whale is the largest animal that has ever lived.",
                "Humpback whales sing long songs that can last for hours.",
                "Whales are mammals. They breathe air and feed their babies milk.",
            ]
        ),
        Subject(
            name: "Orca", articles: ["Orca"], keywords: ["orca", "killer whale"],
            funFacts: [
                "Orcas are actually the largest kind of dolphin.",
                "Orcas live in family groups called pods, and each pod has its own dialect.",
                "Orcas can swim about 50 kilometers per hour (30 mph).",
            ]
        ),
        Subject(
            name: "Shark", articles: ["Shark", "Great white shark"],
            funFacts: [
                "Sharks have been around for more than 400 million years, long before the dinosaurs.",
                "A shark's skeleton is made of cartilage, the same bendy stuff as your nose and ears.",
                "A shark loses and regrows thousands of teeth in its lifetime.",
            ]
        ),
        Subject(
            name: "Octopus", articles: ["Octopus"],
            funFacts: [
                "An octopus has three hearts.",
                "Octopus blood is blue.",
                "An octopus can squeeze through any gap that's bigger than its hard beak.",
            ]
        ),
        Subject(
            name: "Sea Turtle", articles: ["Sea turtle", "Green sea turtle"], keywords: ["sea turtle", "turtle"],
            funFacts: [
                "Sea turtles return to the beach where they hatched to lay their own eggs.",
                "Sea turtles can't pull their heads and flippers into their shells.",
                "Sea turtles can live for decades.",
            ]
        ),
        Subject(
            name: "Jellyfish", articles: ["Jellyfish"], keywords: ["jellyfish", "jelly"],
            funFacts: [
                "Jellyfish have no brain, no heart and no bones.",
                "A jellyfish's body is about 95% water.",
                "Jellyfish have been drifting in the oceans for more than 500 million years.",
            ]
        ),
        Subject(
            name: "Seahorse", articles: ["Seahorse"], keywords: ["seahorse", "hippocampus"],
            funFacts: [
                "Male seahorses carry the babies in a pouch and give birth to them.",
                "A seahorse can look in two different directions at once.",
                "Seahorses hold on to seagrass with their curly tails.",
            ]
        ),
        Subject(
            name: "Clownfish", articles: ["Amphiprioninae"], keywords: ["clownfish", "anemonefish", "amphiprion"],
            funFacts: [
                "Clownfish live safely among the stinging tentacles of sea anemones.",
                "All clownfish are born male, and the biggest one in a group becomes female.",
                "A coating of slime protects clownfish from anemone stings.",
            ]
        ),
        Subject(
            name: "Manta Ray", articles: ["Manta ray"], keywords: ["manta"],
            funFacts: [
                "Manta rays can have wings more than 7 meters (23 feet) wide.",
                "Manta rays are gentle giants that eat tiny plankton.",
                "Manta rays glide through the water by flapping their wings like a bird.",
            ]
        ),
        Subject(
            name: "Sea Otter", articles: ["Sea otter"], keywords: ["sea otter", "otter"],
            funFacts: [
                "Sea otters hold hands while they sleep so they don't drift apart.",
                "Sea otters have the thickest fur of any animal.",
                "Sea otters use rocks as tools to crack open shellfish.",
            ]
        ),
        Subject(
            name: "Starfish", articles: ["Starfish"], keywords: ["starfish", "sea star"], leadFile: "File:Estrella de mar de espinas rojas (Protoreaster linckii), Zanzíbar, Tanzania, 2024-06-01, DD 06.jpg",
            funFacts: [
                "Starfish, also called sea stars, have no brain and no blood.",
                "A starfish can grow back an arm it has lost.",
                "Most starfish have five arms, but some have more than 20.",
            ]
        ),
    ])

    static let farmAnimals = PhotoCategory(title: "Farm Animals", subjects: [
        Subject(
            name: "Cow", articles: ["Cattle", "Dairy cattle"], keywords: ["cow", "cattle", "calf", "bull"],
            funFacts: [
                "A cow's stomach has four compartments.",
                "Cows have best friends and get upset when they're apart.",
                "A cow can drink around 100 liters (25 gallons) of water a day.",
            ]
        ),
        Subject(
            name: "Pig", articles: ["Pig"], keywords: ["pig", "piglet", "sow", "boar"],
            funFacts: [
                "Pigs are very smart, as clever as many dogs.",
                "Pigs roll in mud to stay cool because they can't sweat much.",
                "Baby pigs are called piglets.",
            ]
        ),
        Subject(
            name: "Horse", articles: ["Horse"], keywords: ["horse", "foal", "mare", "stallion"],
            funFacts: [
                "Horses can sleep standing up.",
                "A baby horse, called a foal, can stand up within about an hour of being born.",
                "A horse's eyes are on the sides of its head, so it can see almost all the way around.",
            ]
        ),
        Subject(
            name: "Sheep", articles: ["Sheep"], keywords: ["sheep", "lamb", "ewe"],
            funFacts: [
                "Sheep can recognize the faces of other sheep, and of people too.",
                "A sheep's wool keeps growing until it is shorn.",
                "Sheep have rectangular pupils that give them a very wide view.",
            ]
        ),
        Subject(
            name: "Goat", articles: ["Goat"],
            funFacts: [
                "Goats are excellent climbers and can even climb trees.",
                "Baby goats are called kids.",
                "Goats are curious and clever, and can learn to open gates.",
            ]
        ),
        Subject(
            name: "Chicken", articles: ["Chicken"], keywords: ["chicken", "hen", "rooster", "chick"],
            funFacts: [
                "Chicks start chirping inside the egg before they hatch.",
                "A hen can lay almost one egg a day.",
                "People have kept chickens for thousands of years.",
            ]
        ),
        Subject(
            name: "Duck", articles: ["Duck"], keywords: ["duck", "mallard"],
            funFacts: [
                "A duck's feathers stay dry because they are coated with oil.",
                "Baby ducks, called ducklings, can swim soon after hatching.",
                "A duck's webbed feet work like paddles.",
            ]
        ),
        Subject(
            name: "Donkey", articles: ["Donkey"],
            funFacts: [
                "Donkeys have big ears that help them hear sounds from far away.",
                "Donkeys are strong and sure-footed, so they can carry loads along rocky paths.",
                "A donkey's loud call is called a bray.",
            ]
        ),
        Subject(
            name: "Turkey", articles: ["Domesticated turkey"],
            funFacts: [
                "Male turkeys, called toms, fan their tails and gobble to show off.",
                "Turkeys have a flap of skin under the chin called a wattle.",
                "Baby turkeys are called poults.",
            ]
        ),
        Subject(
            name: "Llama", articles: ["Llama"],
            funFacts: [
                "Llamas hum to each other.",
                "Llamas come from the Andes mountains in South America.",
                "Some farmers keep llamas to guard their sheep.",
            ]
        ),
        Subject(
            name: "Yak", articles: ["Yak", "Domestic yak"],
            funFacts: [
                "Yaks live high in the mountains, where the air is thin and very cold.",
                "A thick, shaggy coat keeps yaks warm even in freezing weather.",
                "Yaks have big lungs and hearts that help them breathe in the thin mountain air.",
            ]
        ),
    ])

    static let space = PhotoCategory(title: "Space", subjects: [
        Subject(
            name: "Sun", articles: ["Sun"], keywords: ["sun", "solar"], plainBackdrop: true,
            funFacts: [
                "The Sun is so big that about 1.3 million Earths could fit inside it.",
                "Sunlight takes about 8 minutes to reach Earth.",
                "The Sun is a star made mostly of hydrogen and helium.",
            ]
        ),
        Subject(
            name: "Moon", articles: ["Moon"], keywords: ["moon", "lunar"], plainBackdrop: true,
            funFacts: [
                "The Moon is slowly drifting away from Earth, about 3.8 centimeters (1.5 inches) a year.",
                "The Moon always shows us the same face.",
                "Twelve people have walked on the Moon.",
            ]
        ),
        Subject(
            name: "Earth", articles: ["Earth"], plainBackdrop: true,
            funFacts: [
                "Earth is the only planet we know of that has life.",
                "About 71% of Earth's surface is covered by water.",
                "Earth is about 4.5 billion years old.",
            ]
        ),
        Subject(
            name: "Mercury", articles: ["Mercury (planet)"], plainBackdrop: true,
            funFacts: [
                "Mercury is the smallest planet and the closest to the Sun.",
                "A year on Mercury lasts just 88 Earth days.",
                "Mercury has almost no atmosphere, so it is scorching by day and freezing at night.",
            ]
        ),
        Subject(
            name: "Venus", articles: ["Venus"], plainBackdrop: true,
            funFacts: [
                "Venus is the hottest planet, even though Mercury is closer to the Sun.",
                "Venus spins backwards compared with most planets.",
                "A day on Venus is longer than its year.",
            ]
        ),
        Subject(
            name: "Mars", articles: ["Mars"], keywords: ["mars", "martian"], plainBackdrop: true,
            funFacts: [
                "Mars is called the Red Planet because of its rusty iron dust.",
                "Olympus Mons on Mars is the tallest known volcano in the solar system.",
                "Mars has two small moons, Phobos and Deimos.",
            ]
        ),
        Subject(
            name: "Jupiter", articles: ["Jupiter"], plainBackdrop: true,
            funFacts: [
                "More than 1,000 Earths could fit inside Jupiter.",
                "Jupiter's Great Red Spot is a storm bigger than Earth that has raged for hundreds of years.",
                "Jupiter has dozens of moons.",
            ]
        ),
        Subject(
            name: "Saturn", articles: ["Saturn"], plainBackdrop: true,
            funFacts: [
                "Saturn's rings are made of chunks of ice and rock.",
                "Saturn is so light for its size that it would float in a giant bathtub of water.",
                "Saturn has well over 100 moons.",
            ]
        ),
        Subject(
            name: "Uranus", articles: ["Uranus"], plainBackdrop: true,
            funFacts: [
                "Uranus spins on its side.",
                "A year on Uranus lasts 84 Earth years.",
                "Uranus is one of the coldest planets in the solar system.",
            ]
        ),
        Subject(
            name: "Neptune", articles: ["Neptune"], plainBackdrop: true,
            funFacts: [
                "Neptune has the fastest winds in the solar system, over 2,000 kilometers per hour (1,200 mph).",
                "Neptune is the farthest planet from the Sun.",
                "One year on Neptune lasts about 165 Earth years.",
            ]
        ),
        Subject(
            name: "Pluto", articles: ["Pluto"], plainBackdrop: true,
            funFacts: [
                "Pluto is a dwarf planet, smaller than Earth's Moon.",
                "Pluto has a big heart-shaped region of ice.",
                "Pluto takes 248 Earth years to go around the Sun once.",
            ]
        ),
        Subject(
            name: "Space Station", articles: ["International Space Station"], leadFile: "File:STS-119 International Space Station after undocking with earth atmosphere backdrop.jpg",
            funFacts: [
                "The International Space Station circles Earth about every 90 minutes.",
                "Astronauts on the space station see about 16 sunrises every day.",
                "People have lived aboard the space station without a break since the year 2000.",
            ]
        ),
        Subject(
            name: "Space Shuttle", articles: ["Space Shuttle"], keywords: ["space shuttle", "shuttle"],
            funFacts: [
                "The Space Shuttle launched like a rocket and landed like an airplane.",
                "NASA's shuttles flew 135 missions between 1981 and 2011.",
                "Five different space shuttles flew into space.",
            ]
        ),
        Subject(
            name: "Astronaut", articles: ["Astronaut"],
            funFacts: [
                "Astronauts float in space because they are in constant free fall around Earth.",
                "Astronauts grow a few centimeters taller in space.",
                "Astronauts' food and drinks are packaged so they don't float away.",
            ]
        ),
    ])

    static let vehicles = PhotoCategory(title: "Vehicles", subjects: [
        Subject(
            name: "Airplane", articles: ["Airliner"], keywords: ["airliner", "airplane", "airbus", "boeing"],
            funFacts: [
                "A big passenger jet can carry hundreds of people.",
                "Airliners cruise about 10 kilometers (6 miles) up, higher than Mount Everest.",
                "The Wright brothers' first flight, in 1903, lasted just 12 seconds.",
            ]
        ),
        Subject(
            name: "Ambulance", articles: ["Ambulance"],
            funFacts: [
                "Sirens and flashing lights tell other drivers to make way for an ambulance.",
                "The first ambulances were horse-drawn wagons.",
                "The word ambulance comes from a Latin word meaning \"to walk\".",
            ]
        ),
        Subject(
            name: "Bulldozer", articles: ["Bulldozer"],
            funFacts: [
                "A bulldozer pushes dirt with a huge blade at the front.",
                "A bulldozer rides on tracks that spread its weight so it doesn't sink in mud.",
                "The biggest bulldozers weigh more than 100 tonnes.",
            ]
        ),
        Subject(
            name: "Dump Truck", articles: ["Dump truck"],
            funFacts: [
                "A dump truck tips its bed up to slide its load out.",
                "The biggest mining dump trucks have tires about 4 meters (13 feet) tall.",
                "A huge mining dump truck can carry more than 300 tonnes.",
            ]
        ),
        Subject(
            name: "Excavator", articles: ["Excavator"],
            funFacts: [
                "An excavator digs with a hydraulic arm powered by pressurized oil.",
                "An excavator's cab can spin all the way around while its tracks stay still.",
                "Excavators use different attachments, like buckets, grabbers and hammers.",
            ]
        ),
        Subject(
            name: "Fire Truck", articles: ["Fire engine"], keywords: ["fire engine", "fire truck", "fire apparatus"],
            funFacts: [
                "A fire truck can carry thousands of liters of water.",
                "Some fire trucks have ladders that stretch about 30 meters (100 feet).",
                "Dalmatians once ran alongside horse-drawn fire engines.",
            ]
        ),
        Subject(
            name: "Garbage Truck", articles: ["Garbage truck"], keywords: ["garbage truck", "refuse"],
            funFacts: [
                "Garbage trucks squish trash together so they can carry more.",
                "A garbage truck's hydraulic arm lifts and tips the bins.",
                "Some garbage trucks run on electricity or natural gas.",
            ]
        ),
        Subject(
            name: "Helicopter", articles: ["Helicopter"],
            funFacts: [
                "Helicopters can take off straight up, hover and even fly backwards.",
                "A helicopter's spinning blades work like wings.",
                "A small tail rotor stops a helicopter from spinning around.",
            ]
        ),
        Subject(
            name: "Police Car", articles: ["Police car"], keywords: ["police"],
            funFacts: [
                "Police cars have lights and sirens to warn other drivers.",
                "The first motor police vehicle, in 1899, was electric.",
                "Police cars carry radios so officers can talk to each other.",
            ]
        ),
        Subject(
            name: "School Bus", articles: ["School bus"],
            funFacts: [
                "School buses in North America are painted a special bright yellow.",
                "Flashing red lights and a stop sign tell other drivers to stop for children.",
                "School buses carry millions of kids to school every day.",
            ]
        ),
        Subject(
            name: "Tractor", articles: ["Tractor"],
            funFacts: [
                "Tractors have huge back tires that grip soft soil.",
                "Tractors pull plows, seeders and trailers.",
                "The word tractor comes from a Latin word meaning \"to pull\".",
            ]
        ),
        Subject(
            name: "Train", articles: ["Train"], keywords: ["train", "locomotive"],
            funFacts: [
                "Some bullet trains travel faster than 300 kilometers per hour (186 mph).",
                "Trains roll on steel wheels along steel rails, which saves energy.",
                "The first steam locomotives ran in the early 1800s.",
            ]
        ),
    ])

    /// Every category, in display order.
    static let all = [animals, oceanAnimals, farmAnimals, dinosaurs, space, vehicles]

    /// The genus name is the article title and the Commons category prefix.
    private static func dinosaur(_ name: String, article: String? = nil, leadFile: String, gameFile: String, funFacts: [String]) -> Subject {
        let genus = article ?? name
        return Subject(
            name: name,
            articles: [genus],
            style: .paleoart,
            commonsCategories: ["\(genus) life restorations", "\(genus) models"],
            leadFile: "File:\(leadFile)",
            gameFile: "File:\(gameFile)",
            funFacts: funFacts
        )
    }
}
