--!nonstrict
-- AvatarPool: the looks the civilians wear (CivilianService builds one per pool entry; no two live civilians share a look
-- or a hair). 2026-12-03 round 3 (developer: "I want the players with atleast full classic shirts and pants, different
-- accessories, each civilian being a unique individual"):
--   users    players whose avatar wears a classic shirt and classic pants, a hair and only rigid accessories (screened
--            in Studio from random ids: 2770 tried, 48 kept; the username is never shown)
--   outfits  composed from Creator Store catalog items (v2 search, 2026-12-03): a classic shirt and classic pants, each
--            worn by one outfit only, a hair (spread so few repeat), one or two accessories (hat, glasses, neck, back,
--            waist) and a skin tone (CivilianService SKIN, 0-based), on the default blocky body; masc and fem items
--            kept apart by name (style "m" or "f", which also picks the first name); novelty, costume, police and
--            weapon items left out. Every outfit was built in Studio (shirt, pants and every accessory loaded) and
--            holds at least one Robux item (the round 2 rule).
-- The trailing comment names the items (shirt + pants + hair + accessories).
return {
	users = {
		149216430, 1881759, 24806680, 399570572, 135133557, 118701856, 267033740, 87384398,
		201683216, 172370936, 316108671, 389043826, 161750348, 311081351, 318813349, 3708838632,
		298492028, 552856136, 3032401523, 183917747, 309953321, 3109728759, 2886449902, 3461828186,
		2928458281, 362630651, 4952397821, 4051376677, 820148608, 2043439634, 1772960833, 1469036512,
		3043249999, 2616018485, 3887220514, 1341012972, 4914378775, 261100409, 524424283, 127733325,
		618239643, 4816786052, 1515784915, 4637019769, 319269013, 4447304409, 891621577, 3762896622,
	},
	outfits = {
		{ s = 4481684165, p = 84874296609938, h = 5100703261, face = 5030224026, back = 13398965847, skin = 0, style = "f" }, -- Black And Red Gradient + gray rockstar 'rebirth + Afro + Glasses + Black Electric Guitar 
		{ s = 12151887132, p = 7552481160, h = 14892162637, hat = 17815399600, face = 12014310349, skin = 5, style = "m" }, -- Puffer + TIO, Dude Man, or "??? + Fluffy Messy Hair(Blac + Low Thin Round Glasses + Distressed Black Hat b
		{ s = 95648465295243, p = 15728190924, h = 398673196, hat = 1038669, skin = 0, style = "f" }, -- black/grey windbreaker + [-] Jeans With Stars + Blonde Action Ponytail + Italian Ski Cap
		{ s = 382537702, p = 16124305995, h = 4875445470, hat = 21681881, back = 4772253628, skin = 3, style = "m" }, -- Teal Shirt + red rockstar astray st + Black Short Parted Hai + Acoustic Guitar + Black Fur Cap
		{ s = 7183925246, p = 4525654109, h = 6983883787, neck = 99860652, skin = 6, style = "f" }, -- tan flannel w white sh + Gray Suit Trousers 192 + Box Braids + Crimson Winter Scarf
		{ s = 41173533, p = 7189083561, h = 9244024443, hat = 5972859807, face = 15028865476, skin = 1, style = "m" }, -- SALERed And Black Jack + all black pants + Side Part - Red + Black Basic Beanie + ROakly Sunglasses (Bla
		{ s = 6323767104, p = 5197702014, h = 7193397693, hat = 5063333303, skin = 0, style = "f" }, -- GRDN XNGL White Sweate + Cute ripped Jeans Y2k  + Short Fringe - Blonde + Super Beanie Red
		{ s = 8354750531, p = 12719043468, h = 7193452166, back = 6473601330, skin = 5, style = "m" }, -- Roadman Gray Puffer Ja + Black + Short Curls - Black + Black Backpack (1.0)
		{ s = 12116667358, p = 11792866673, h = 6471985057, hat = 96079043, face = 8970227661, skin = 3, style = "f" }, -- black suit + white shorts w lace so + Side Parted Afro + Extreme Headphones + 3.0 Black Round Jewell
		{ s = 7408309607, p = 3695800248, h = 11630630438, face = 6377083048, back = 4772253628, skin = 5, style = "m" }, -- black polo puffer jack + MU Black Camo Joggers  + Big Fluffy Afro Black + Acoustic Guitar + Black RG Glasses
		{ s = 988472078, p = 114233303398328, h = 11293159373, hat = 6904816146, face = 5066678986, skin = 4, style = "f" }, -- TH+ Denim jacket w flo + denim skirt trendy tig + Country Girl Blonde &  + Pro Gamer Headphones + Black Vintage Glasses
		{ s = 10873370345, p = 7311908227, h = 7193424874, face = 5197222551, skin = 6, style = "m" }, -- Red Racer Shirt / Blaz + Gray Slacks Pants + Medium Middle Part - B + Silver Glasses With Bu
		{ s = 7152018398, p = 116938224737714, h = 11886328486, hat = 14373606021, neck = 4846578500, skin = 9, style = "f" }, -- Red Suit w/ Black Vest + Yellow Lulu Flared Jog + Preppy Braided Wavy Bl + Simple White Shiny Hea + Silver Pendant Necklac
		{ s = 8961290630, p = 6990343596, h = 6823338112, hat = 6741179609, neck = 1149617482, skin = 3, style = "m" }, -- vintage faded t shirt + Brown Slacks - + Messy Boy Hair in Blac + Orange Winter Scarf + Fresh Dark Blue Fitted
		{ s = 17486427810, p = 5231190933, h = 15090513796, neck = 4482785969, skin = 8, style = "f" }, -- Tracksuit Mark Variant + casual y2k grey sweatp + Black&Ash Fluffy Wolf  + White Winter Scarf
		{ s = 8367045255, p = 941079641, h = 7193419595, hat = 6682974135, skin = 3, style = "m" }, -- white black stripe jac + I  FOOD OVERALL + Side Part - Brown + The Stars Headphones
		{ s = 2551999821, p = 11791323358, h = 5318404973, neck = 5355321395, skin = 3, style = "f" }, -- Denim Windbreaker + cute white flower prep + Brown Half Up Ponytail + Silver Link Chain
		{ s = 1605623286, p = 7219614191, h = 9244122897, hat = 12920022570, skin = 5, style = "m" }, -- MU Gray Camo Windbreak + black trousers with ch + Straight Bangs - Red + Shiny Basic Headphones
		{ s = 5944908855, p = 6111376717, h = 5318586729, face = 5030224026, neck = 323420663, skin = 0, style = "f" }, -- preppy boho aesthetic  + y2k black jeans ripped + Low Afro with Braid -  + Glasses + Purple Winter Scarf
		{ s = 12301818376, p = 83286201, h = 6441537838, hat = 5925477601, skin = 3, style = "m" }, -- White TurtleNeck + [S] Plain Suit Slacks  + Brown Short Wolf Cut + Floral Baseball Cap [M
		{ s = 96510469, p = 6729811825, h = 7193386173, hat = 4966189894, skin = 3, style = "f" }, -- Black Hoodie + HeadPho + Red Gap Joggers + Side Part - Blonde + Quality Black Headphon
		{ s = 5805315652, p = 382537569, h = 6413085241, hat = 4904891637, skin = 0, style = "m" }, -- White Tucked Sweater + Black Jeans + Black Swept Hair + Black Trendy Hat
		{ s = 13916825333, p = 14775958871, h = 7259123616, face = 6377083048, skin = 6, style = "f" }, -- Turtleneck Sweater Cro + baggy gym sweatpants + Black Messy Hairstyle + Black RG Glasses
		{ s = 11102389630, p = 144076760, h = 9244125859, face = 62690529, neck = 323420663, skin = 8, style = "m" }, -- Red Gradient Bars Hood + Dark Green Jeans + Curly Afro - Blonde + Purple Winter Scarf + Thick Rimmed Glasses 3
		{ s = 6147087910, p = 15418844186, h = 5318442378, hat = 417456713, face = 5098092208, skin = 9, style = "f" }, -- cardigan indie pink ch + white balenci tracks e + Afro Ponytails and Bra + Retro White Sunglasses + Flipped Bill Skater Ca
		{ s = 9174209205, p = 7071841238, h = 6993754725, face = 4143016822, neck = 99266546, skin = 2, style = "m" }, -- Boys Black Flannel.png + Black Formal Slacks - + Straight Bangs - Black + Ostrichsized Winter Sc + Vintage Glasses
		{ s = 13596707043, p = 5706164157, h = 4935030295, hat = 5945411921, face = 12014310349, skin = 3, style = "f" }, -- y2k White Shirt + Black Shorts + Blonde Royal Braid + Low Thin Round Glasses + Cute White Winter Bean
		{ s = 15949348665, p = 3736755873, h = 9244070571, hat = 12920022570, back = 6473601330, skin = 0, style = "m" }, -- Sae Itoshi Tracksuit [ + vintage grunge plaid t + Sideswept Dreads - Bro + Shiny Basic Headphones + Black Backpack (1.0)
		{ s = 6138452212, p = 6795197835, h = 9244137452, face = 12395517308, neck = 16332365686, skin = 1, style = "f" }, -- Pink softie cardigan + brown plaid trousers | + Short Curls - Cool Bro + Black and Silver Squar + Blue Bulky Goofy Scarf
		{ s = 5018894967, p = 103924626148986, h = 7193451306, hat = 6682974135, skin = 9, style = "m" }, -- ROADMAN PUFFER JACKETS + Examination Menlonian  + Curly Afro - Cool Brow + The Stars Headphones
		{ s = 5380416396, p = 124000294634704, h = 16199914545, face = 8852604778, neck = 16332365686, skin = 5, style = "f" }, -- (  ) Pink turtleneck w + white rockstar star sw + Short Wolf Cut(Brown) + Blue Bulky Goofy Scarf + Black Frame Sunglasses
		{ s = 98749408522376, p = 6689299375, h = 7193405096, hat = 4603805914, skin = 9, style = "m" }, -- Black Puffer Studded G + Brown trousers w milit + Curly Fade - Black + Slouchy Beanie in Tota
		{ s = 18842816668, p = 13692756781, h = 9244091757, hat = 1038669, skin = 7, style = "f" }, -- Windbreaker v1 + joggers + Medium Middle Part - R + Italian Ski Cap
		{ s = 6870741803, p = 6347120811, h = 7193449810, neck = 323420663, back = 8210597039, skin = 4, style = "m" }, -- Moncler Black Puffer V + Leather Trousers with  + Straight Bangs - Brown + Purple Winter Scarf + Simple Backpack
		{ s = 7907055880, p = 1528011420, h = 1708329071, hat = 6810623653, skin = 6, style = "f" }, -- Cute Aesthetic Vintage + Grey and white sweatpa + Black Action Ponytail + Black Angled Backwards
		{ s = 5670318143, p = 118355294551741, h = 9243995099, hat = 417456713, skin = 1, style = "m" }, -- red kappa tracksuit w  + SOUTH JERSEY | Archive + Short and Sleek - Red + Flipped Bill Skater Ca
		{ s = 17460412787, p = 16946163666, h = 5918943777, hat = 16150927739, back = 6473601330, skin = 3, style = "f" }, -- Grey Saint jacket + minion overall bottoms + Aesthetic blonde wavy  + Beanie + Black Backpack (1.0)
		{ s = 10752453625, p = 11426007057, h = 376526888, face = 5031008665, neck = 99860652, skin = 7, style = "m" }, -- grey and black striped + Fear of God Essentials + Straight Blonde Hair + Playful Sunglasses in  + Crimson Winter Scarf
		{ s = 8914550516, p = 78744557958332, h = 7154650092, hat = 17627081584, skin = 9, style = "f" }, -- North Face | White Gra + ugg shorts + Aesthetic black ponyta + Black Buckle Belt Bere
		{ s = 6438281871, p = 93927860480576, h = 11748367474, hat = 15930212872, waist = 71865439963352, skin = 3, style = "m" }, -- Green Blazer & Beige C + Old money beige slacks + Black Curly Afro + Resting Trendy Headpho + gyaru belt w chain det
		{ s = 6251765807, p = 3940700599, h = 15106303028, hat = 14066403646, skin = 4, style = "f" }, -- red cute valentine car + thrifted 90s cargo bei + Long Straight Fanned H + Black Star Headphones
		{ s = 8897094086, p = 17611613734, h = 11207845538, face = 12014310349, back = 4772253628, skin = 5, style = "m" }, -- Blue Fade Hoodie Frost + Raf 19aw Corduroy Slac + Afro Taper Fade + Acoustic Guitar + Low Thin Round Glasses
		{ s = 6618059208, p = 6288238450, h = 6203040671, hat = 9057715328, skin = 5, style = "f" }, -- Argyle brown cardigan  + Gym sports Black White + Cute Afro Puff + EUREKA TRUCKER CAP -- 
		{ s = 101861659317016, p = 382537950, h = 9174355709, face = 4143016822, neck = 16726923765, skin = 4, style = "m" }, -- Sae Itoshi Tracksuit [ + Jean Shorts with White + Sideswept Dreads - Bla + Cartoony Purple Scarf + Vintage Glasses
		{ s = 5437560505, p = 7704298975, h = 9244131570, hat = 5945411921, face = 5066678986, skin = 8, style = "f" }, -- cropped pink puffer ja + Light Blue Joggers + Curly Afro - Red + Black Vintage Glasses + Cute White Winter Bean
		{ s = 3876837357, p = 5168804217, h = 12432342407, hat = 5102415222, face = 5030224026, skin = 5, style = "m" }, -- Champion X KICKZ 25th  + pants fuego arcoiris c + Faded Edgar Cut + Luxury Stylish Hat + Glasses
		{ s = 6862266654, p = 137549494706889, h = 10084537101, hat = 12920022570, skin = 2, style = "f" }, -- cottage core fairy vin + '' cute black sweatpan + Aesthetic Long Y2k Mes + Shiny Basic Headphones
		{ s = 7285393526, p = 2881569832, h = 9244014391, face = 8970227661, skin = 3, style = "m" }, -- Black Suit w Red Turtl + gingham overalls w whi + Curly Fade - Red + 3.0 Black Round Jewell
		{ s = 4380261167, p = 6788903446, h = 7667707103, face = 5066678986, skin = 7, style = "f" }, -- Turtleneck - Black + White Skirt with Socks + Wolf Cut Black Hair (3 + Black Vintage Glasses
		{ s = 1434758281, p = 5556878025, h = 9244021842, face = 4197739997, skin = 0, style = "m" }, -- MU Black Flannel w/ Bl + mens ripped black trou + Side Part - Black + Reading Glasses
		{ s = 11866387021, p = 117436666145142, h = 7154637981, face = 5030224026, back = 4772253628, skin = 1, style = "f" }, -- windbreaker + White pants + Aesthetic brown ponyta + Glasses + Acoustic Guitar
		{ s = 5519691450, p = 12735179868, h = 9244038785, face = 5031008665, back = 9120660502, skin = 7, style = "m" }, -- Generic FBI windbreake + Essential Modern Slack + Surfer - Red + Big Black Backpack + Playful Sunglasses in 
		{ s = 5945435415, p = 83921242743282, h = 9244060144, hat = 8571437919, skin = 5, style = "f" }, -- Moncler Black Puffer J + gray aeropostale sweat + Top Knot - Brown + Simple Headphones v2
		{ s = 92702770045569, p = 470337900, h = 9243987340, neck = 7491833580, skin = 0, style = "m" }, -- Under Armour Zip Up Wi + [CB] White Slacks + Short and Sleek - Blon + Black Cozy Scarf (1.0)
		{ s = 1140445462, p = 14978311000, h = 16199722680, hat = 11844386607, back = 417455866, skin = 5, style = "f" }, -- Black cropped hoodie + Pink joggers w af1s ba + Short Wolf Cut(Black) + Sticker Headphones + Guitar Backpack
		{ s = 9024906110, p = 1174596088, h = 9243992729, hat = 1038669, skin = 4, style = "m" }, -- Grey Sweater + Ripped Black Jeans w/  + Short and Sleek - Blac + Italian Ski Cap
		{ s = 4507952298, p = 398633812, h = 6148758946, hat = 6741179609, back = 13398965847, skin = 1, style = "f" }, -- Turtleneck - White + Black Jeans with White + Long Pulled 90's Afro  + Black Electric Guitar  + Fresh Dark Blue Fitted
		{ s = 6570558718, p = 4850817273, h = 376548738, face = 12931836677, back = 12246126589, skin = 3, style = "m" }, -- Grey Blazer & Shirt +  + [Obleceni] Grey Slacks + Brown Charmer Hair + Canvas Backpack + Black Frame Glasses
		{ s = 8576240322, p = 111232948250242, h = 9244095135, hat = 6741179609, face = 6774584712, skin = 4, style = "f" }, -- Black jersey crop jack + 2000s FRJ Jeans wash j + Pony Tail - Blonde + Fancy Stylish Glasses + Fresh Dark Blue Fitted
		{ s = 7977084514, p = 8371910271, h = 9244033194, hat = 15930212872, neck = 104446747191536, skin = 1, style = "m" }, -- Yakuza 0 Kazuma Kiryu  + low rise jean shorts + Surfer - Brown + 3.0 Plaid Scarf Brown  + Resting Trendy Headpho
		{ s = 398634295, p = 11444694970, h = 7193445686, hat = 18956003374, neck = 106945918497904, skin = 5, style = "f" }, -- Pastel Starburst Top w + Pink pleated skirt coq + Wavy Middle Part - Blo + 3.0 Plaid Scarf White  + Pod Headphones (On Hea
		{ s = 6772531724, p = 382538503, h = 18502072247, back = 73892547414568, skin = 5, style = "m" }, -- Fresh Dark Blue Fitted + Black Jeans with Sneak + Athena's voluminous cu + Stickered Black Guitar
		{ s = 6726897383, p = 129458426, h = 82011899163784, hat = 8571464395, neck = 104446747191536, skin = 3, style = "f" }, -- Black-red-champion-hoo + Jeans + Freeform Afro + 3.0 Plaid Scarf Brown  + Simple Headphones
		{ s = 12542424922, p = 15365931703, h = 11680930295, hat = 3210191970, skin = 9, style = "m" }, -- White Tracksuit Hoodie + || Fetti World x Jogge + Rockstar Shaggy Cut (B + Buddy's Black Cap
		{ s = 7724798674, p = 12770260669, h = 6343739230, waist = 17442064107, skin = 9, style = "f" }, -- cottage core lilac pur + shorts + Glamorous Ponytail in  + Grommet Belt With Chai
		{ s = 5140453927, p = 6555794614, h = 9244067444, face = 4197739997, skin = 8, style = "m" }, -- light blue champion sw + White Suit 'n' Black V + Sideswept Dreads - Blo + Reading Glasses
		{ s = 14453435091, p = 16210013264, h = 12913266387, neck = 5890477424, skin = 4, style = "f" }, -- Turtleneck Sweater w/  + black skirt leg warmer + Straight Long Hime Cut + Black Scarf (1.0)
		{ s = 7021249548, p = 12598481285, h = 10323360626, hat = 4585208852, back = 13398965847, skin = 2, style = "m" }, -- Black and White Hoodie + cargo pants grey black + Black Fluffy Middle Sw + Black Electric Guitar  + Tall Beanie
		{ s = 5097955152, p = 10312693669, h = 11289622561, neck = 4482785969, back = 6473601330, skin = 8, style = "f" }, -- White w/ Pink Stripes  + pink smiley skirt y2k  + Preppy Braided Hair (B + Black Backpack (1.0) + White Winter Scarf
		{ s = 6902470101, p = 17047192628, h = 5644883846, neck = 4369396289, back = 5355822816, skin = 0, style = "m" }, -- shin's blazer + Black & White Sp5der O + Cool Boy Hair + Black Winter Scarf + Black Electric Guitar
		{ s = 128012304257533, p = 12253122051, h = 4684968628, face = 62690529, back = 9120660502, skin = 1, style = "f" }, -- cardigan + Pink Y2k Cute Vintage  + Shimmering Brown Frenc + Big Black Backpack + Thick Rimmed Glasses 3
		{ s = 9069617976, p = 9546752162, h = 7193401217, face = 12395517308, skin = 3, style = "m" }, -- brown flannel jacket p + Black Air Force 1 Trou + Short Fringe - Black + Black and Silver Squar
		{ s = 6187963289, p = 13160303665, h = 13745548, hat = 8571464395, skin = 0, style = "f" }, -- grey cardigan + Girls Grey Ripped Jean + Cinnamon Hair + Simple Headphones
		{ s = 4400144263, p = 13063157758, h = 15728271241, hat = 5972859807, skin = 7, style = "m" }, -- Red Oofer Squad Windbr + Jogging Pants + Wolf Cut Messy Mullet  + Black Basic Beanie
		{ s = 6803230978, p = 7058205880, h = 5860180256, face = 12395517308, skin = 4, style = "f" }, -- vintage argyle dark sc + brown skirt w shoes/so + Brown Braided Ponys + Black and Silver Squar
		{ s = 6553589977, p = 3734685599, h = 15089852977, face = 5197222551, skin = 8, style = "m" }, -- White Suit w/ Black Ve + black sweatpants w whi + Fluffy Wolf Cut(Black) + Silver Glasses With Bu
		{ s = 144505133, p = 18287218134, h = 16630147, hat = 9057715328, back = 10235145483, skin = 1, style = "f" }, -- (STILL WORKS!) Hoodie  + adidas Full Trackie Tr + Beautiful Hair for Bea + Graffiti Vandals Backp + EUREKA TRUCKER CAP -- 
		{ s = 1431276681, p = 113381074717005, h = 6441556987, neck = 104446747191536, skin = 8, style = "m" }, -- MU Red Flannel w/ Blac + asics joggers w blue a + Black Short Wolf Cut + 3.0 Plaid Scarf Brown 
		{ s = 11943285508, p = 7001843110, h = 5832853378, face = 12395517308, skin = 1, style = "f" }, -- Black romper W/brown v + Butterfly ripped pants + Blonde Braided Buns + Black and Silver Squar
		{ s = 8819330728, p = 7116927338, h = 12143093583, neck = 15006904921, skin = 0, style = "m" }, -- 16ou jersey tracksuit  + black champion jogger  + Orange Curly Afro + Rockstar's Scarf | Bla
		{ s = 12142438478, p = 113892283396110, h = 7032734415, neck = 4369396289, skin = 5, style = "f" }, -- suit + Turquoise Lulu Flared  + Aesthetic Fluffy Ponyt + Black Winter Scarf
		{ s = 7111939125, p = 9612803980, h = 9244134513, face = 125369932, skin = 2, style = "m" }, -- Tanjiro Kamado // Kime + Grey Joggers w/ Pink D + Short Curls - Blonde + Hipster Glasses
		{ s = 8056425849, p = 7914338666, h = 7323152045, hat = 13950142611, face = 4197739997, skin = 5, style = "f" }, -- brown flannel cottage  + preppy sweatpants + Pixie Cut + Reading Glasses + Modern Headphones
		{ s = 6554199135, p = 82747985761615, h = 7193448988, hat = 417456713, skin = 8, style = "m" }, -- Purple Suit w/ Black V + Black Essentials Sweat + Straight Bangs - Blond + Flipped Bill Skater Ca
		{ s = 3709981860, p = 6314613214, h = 5890690147, neck = 12868986464, back = 12283967892, skin = 7, style = "f" }, -- MU Black Denim Jacket  + black pleated skirt || + Popstar Hair + Large Dark Scarf + [3.0 version] Canvas B
		{ s = 6365455814, p = 5868091444, h = 9243976603, face = 4936055418, skin = 9, style = "m" }, -- Boys techwear black bl + Vlone Joggers + Short Fringe - Brown + Retro Sunglasses
		{ s = 6575384433, p = 6456498033, h = 9174354743, hat = 12803855954, neck = 99860652, skin = 0, style = "f" }, -- y2k vintage brown v ne + White Slender Trousers + Top Knot - Black + Glossy Red Baseball Ca + Crimson Winter Scarf
		{ s = 7834727434, p = 6861834587, h = 123019962161576, face = 6774584712, skin = 3, style = "m" }, -- PSG Tracksuit Shirt |  + Mafia Black Tuxedo Sla + Curly Fringe Afro Low  + Fancy Stylish Glasses
		{ s = 6507772849, p = 4899180116, h = 9244114211, neck = 106945918497904, back = 18237894851, skin = 7, style = "f" }, -- (AG) Black Shirt no Ha + white softie skirt pre + Wavy Middle Part - Red + Classic Black Guitar C + 3.0 Plaid Scarf White 
		{ s = 5901722218, p = 15990040030, h = 13556539138, hat = 13685386315, face = 62690529, skin = 3, style = "m" }, -- Blue Windbreaker + Grey Polo Joggers w/ B + Soft Wolf Cut(Black) + Y2K Multiverse Boy Bea + Thick Rimmed Glasses 3
		{ s = 4047884939, p = 10942058142, h = 7062039086, face = 15028865476, skin = 8, style = "f" }, -- My Favorite Pizza Shir + duck fisherman hat ove + Brown Popular Shoulder + ROakly Sunglasses (Bla
		{ s = 9713756211, p = 398635338, h = 63690008, neck = 323420663, back = 13398965847, skin = 9, style = "m" }, -- flannel + Ripped Skater Pants + Pal Hair + Black Electric Guitar  + Purple Winter Scarf
		{ s = 92653686916154, p = 15912447479, h = 7284206648, hat = 11980155260, skin = 7, style = "f" }, -- frutiger aero | aqua w + blue sp5der sweatpants + Aesthetic Split Bangs  + Blue Headphones Cute E
		{ s = 6365062265, p = 10185826256, h = 62234425, neck = 104446747191536, skin = 3, style = "m" }, -- Brown Plaid Jacket w/  + My Melody Pink Jumper  + Brown Hair + 3.0 Plaid Scarf Brown 
		{ s = 6554208237, p = 382537806, h = 14815761, face = 4143016822, neck = 1149617482, skin = 3, style = "f" }, -- Orange Suit w/ Black V + Jean Shorts + Black and Red + Orange Winter Scarf + Vintage Glasses
		{ s = 6554202849, p = 91004270828142, h = 7193450455, hat = 14462497, skin = 2, style = "m" }, -- Crimson Suit w/ Black  + SOUTH JERSEY | Pink Sp + Curly Afro - Black + Biker Cap
		{ s = 6688743465, p = 6102772917, h = 15069727041, back = 417455866, skin = 5, style = "f" }, -- Realistic Black Moncle + pastel pink skirt : * + Black Fluffy Curly Afr + Guitar Backpack
		{ s = 17719458080, p = 5889576789, h = 16179369065, hat = 8571437919, skin = 9, style = "m" }, -- white polo vest w/ whi + Slacks + Big Afro + Simple Headphones v2
		{ s = 8677869636, p = 91321960147976, h = 9244097555, back = 4772253628, skin = 3, style = "f" }, -- Nle Choppa "Outfit"  B + black pant + Pony Tail - Brown + Acoustic Guitar
		{ s = 6704178614, p = 5727974213, h = 9244010432, face = 51245241, back = 4772253628, skin = 0, style = "m" }, -- Pink Tracksuit Top + TAP Black Sweatpants + Curly Fade - Brown + Sleek Sunglasses + Acoustic Guitar
		{ s = 5644827120, p = 125379758640090, h = 9244150641, neck = 7491833580, skin = 8, style = "f" }, -- Cute 'n' Cozy Cropped  + Green Embedded Supreme + Braided Hair - Cool Br + Black Cozy Scarf (1.0)
		{ s = 144076436, p = 9659287787, h = 9244008307, hat = 14373606021, skin = 2, style = "m" }, -- Grey Striped Shirt wit + NBA Black Jeans Red Sn + Curly Fade - Blonde + Simple White Shiny Hea
		{ s = 13000374005, p = 398634487, h = 4935029747, hat = 14373606021, back = 12246126589, skin = 4, style = "f" }, -- blue mizuiro anime tra + Beautiful You Jeans + Black Royal Braid + Simple White Shiny Hea + Canvas Backpack
		{ s = 8417043268, p = 6824930378, h = 6441570748, face = 6377083048, neck = 8165359177, skin = 3, style = "m" }, -- NBA Black n White Kobe + gray sweatpants + Red Short Wolf Cut + Black RG Glasses + White 70s Neck Scarf
		{ s = 5494216313, p = 15100022613, h = 11909174463, hat = 6829037334, neck = 99266546, skin = 2, style = "f" }, -- white tube top w/ gree + cute pretty pink baby  + Preppy braided messy p + Backwards White Iconic + Ostrichsized Winter Sc
		{ s = 79477522770221, p = 13925546056, h = 9174353649, waist = 12817978239, skin = 4, style = "m" }, -- White Sweater + Black Sp5der Joggers W + Surfer - Black + White Rhinestone Belt 
		{ s = 12859984269, p = 10593506606, h = 9067113301, back = 12246126589, skin = 4, style = "f" }, -- Khaki Vest w/ Tats + strawberri overalls (= + Aesthetic Y2k Messy Po + Canvas Backpack
		{ s = 16861359268, p = 6761904559, h = 9244145658, back = 13398965847, skin = 4, style = "m" }, -- SG| Orange Sadity Trac + Black Business Slacks  + Short Curls - Red + Black Electric Guitar 
		{ s = 125157548394108, p = 17453089888, h = 7193448258, hat = 6810623653, neck = 104446747191536, skin = 9, style = "f" }, -- ROCKSTAR Hoodie (Black + pink aero shorts + Wavy Middle Part - Bro + Black Angled Backwards + 3.0 Plaid Scarf Brown 
		{ s = 7152051152, p = 1080702665, h = 9244029916, hat = 14066397176, face = 4197739997, skin = 8, style = "m" }, -- White Suit w/ Black Ve + Tony Soprano Khaki Sla + Surfer - Blonde + White Star Headphones + Reading Glasses
		{ s = 5004276760, p = 15476545612, h = 2956239660, hat = 6810623653, skin = 2, style = "f" }, -- Plaid Girly Pink Blaze + Pink Soft Preppy Skirt + Belle Of Belfast Long  + Black Angled Backwards
		{ s = 849118115, p = 531606150, h = 7193437847, neck = 16726928285, skin = 4, style = "m" }, -- CHEAPRed Flannel Jacke + Sweatpants + Medium Middle Part - B + Cartoony White Scarf
		{ s = 11946690961, p = 8828281142, h = 13251161977, hat = 14462497, waist = 11704214499, skin = 2, style = "f" }, -- barbie pink juicy cout + cute denim shorts jean + Braided Ponytail(Brown + Biker Cap + Y2K Studded Belt 1.0 (
		{ s = 6032377464, p = 17585422148, h = 6993758617, face = 5030224026, skin = 2, style = "m" }, -- Blue Palm Angels Track + adidas Tracksuit Trous + Short and Sleek - Brow + Glasses
		{ s = 17893223401, p = 15919068731, h = 13251126488, hat = 6682974135, face = 12395517308, skin = 5, style = "f" }, -- adidas Tracksuit Top P + Short jeans com rasgo  + Braided Ponytail(Black + The Stars Headphones + Black and Silver Squar
		{ s = 8515089605, p = 1502628548, h = 9244089488, neck = 16726923765, skin = 6, style = "m" }, -- brown/red vest & blaze + grey plaid trousers w/ + Medium Middle Part - B + Cartoony Purple Scarf
		{ s = 17537503444, p = 88290463293318, h = 16010669183, hat = 1038669, skin = 3, style = "f" }, -- White Puffer Jacket + Black Denim Tears Swea + Side Part Afro Puff In + Italian Ski Cap
		{ s = 107824544192759, p = 10355776762, h = 9243983205, waist = 92428968743584, skin = 0, style = "m" }, -- Blue Supreme Windbreak + Cheap TAP Black Sweatp + Short Fringe - Red + Black Stylish Leather 
		{ s = 11395561078, p = 6549747367, h = 7062042833, face = 15028865476, neck = 106391512510357, skin = 9, style = "f" }, -- cozy off shoulder beig + Orange Joggers w/ Whit + Black Popular Shoulder + ROakly Sunglasses (Bla + Y2K Star Necklace (Whi
		{ s = 6870740544, p = 6451198863, h = 9244082349, hat = 14992239496, face = 4936055418, skin = 7, style = "m" }, -- Moncler Puffer Gilet & + cwc trousers + Sideswept Dreads - Red + [V1] Black Pierced Wid + Retro Sunglasses
		{ s = 6525602599, p = 11797034608, h = 11597599236, neck = 106945918497904, skin = 1, style = "f" }, -- Purple Hoodie(Girls) [ + Black Gray Plaid Schoo + Lush Wavy Hair (Blonde + 3.0 Plaid Scarf White 
		{ s = 84535421752991, p = 10971172769, h = 4773873546, hat = 5972859807, face = 5197222551, skin = 8, style = "m" }, -- Baju putih polos kece + Chrome Hearts Shorts w + Black Low Cut + Black Basic Beanie + Silver Glasses With Bu
		{ s = 6905879940, p = 131497562799118, h = 6005339007, face = 12931836677, skin = 6, style = "f" }, -- kawaii y2k vintage swe + cute hungry caterpilla + Celebrity Ponytails in + Black Frame Glasses
		{ s = 1080387085, p = 7430317002, h = 11680930295, hat = 6902079407, face = 5098092208, skin = 5, style = "m" }, -- BALMAIN | White Blazer + Off White x Supreme Sw + Rockstar Shaggy Cut (B + Retro White Sunglasses + Chunky Headphones
		{ s = 3549994237, p = 109655854018329, h = 6005348300, hat = 9057715328, skin = 8, style = "f" }, -- Japan Hoodie + SOUTH JERSEY | Light O + Aesthetic brown wavy p + EUREKA TRUCKER CAP -- 
		{ s = 6279935515, p = 15116052829, h = 9244038785, face = 4936055418, skin = 2, style = "m" }, -- Black puffer jacket da + made on earth vetement + Surfer - Red + Retro Sunglasses
		{ s = 7285439133, p = 6368246947, h = 9244148336, face = 4143016822, skin = 6, style = "f" }, -- Black Suit w Black Tur + Aesthetic Blue trouser + Braided Hair - Blonde + Vintage Glasses
		{ s = 1175311558, p = 96287733530584, h = 15728271241, face = 5066678986, skin = 4, style = "m" }, -- White Turtleneck Sweat + agnes overalls bottom + Wolf Cut Messy Mullet  + Black Vintage Glasses
		{ s = 17487872227, p = 10108961904, h = 9605313021, face = 6774584712, neck = 104446747191536, skin = 9, style = "f" }, -- grey lulu jacket + 2000s y2k blue short b + Preppy braided loose b + 3.0 Plaid Scarf Brown  + Fancy Stylish Glasses
		{ s = 7337719120, p = 95293495066778, h = 7193405096, hat = 6807837252, waist = 71865439963352, skin = 5, style = "m" }, -- Boys aesthetic y2k swa + Pink Denim Tears Jogge + Curly Fade - Black + gyaru belt w chain det + Backwards Royal Blue
		{ s = 10930362495, p = 6398527447, h = 6501746646, face = 6377083048, back = 8210597039, skin = 3, style = "f" }, -- [SOS] Black Turtleneck + preppy avocado trouser + Popular Girl Blonde &  + Simple Backpack + Black RG Glasses
		{ s = 947580313, p = 14632329625, h = 6441556987, neck = 8165359177, skin = 8, style = "m" }, -- Beige Turtleneck Sweat + White slacks with shin + Black Short Wolf Cut + White 70s Neck Scarf
		{ s = 5640776871, p = 10115059028, h = 5860184632, hat = 8571464395, neck = 4846578500, skin = 9, style = "f" }, -- Purple Luxury cardigan + overalls + Blonde Braided Ponys + Simple Headphones + Silver Pendant Necklac
		{ s = 6293051399, p = 6685274265, h = 9244122897, waist = 71865439963352, skin = 5, style = "m" }, -- Beige Turtleneck + Bro + Navy Blue Slacks W Bla + Straight Bangs - Red + gyaru belt w chain det
		{ s = 11926974726, p = 12380638156, h = 7193455510, hat = 21681881, skin = 3, style = "f" }, -- Red classic silver nec + cargo pants grey black + Braided Hair - Red + Black Fur Cap
		{ s = 15915039862, p = 2895512666, h = 9243983205, face = 51245241, back = 9120660502, skin = 6, style = "m" }, -- Realistic White Tee Sh + Buisness Slacks + Short Fringe - Red + Sleek Sunglasses + Big Black Backpack
		{ s = 6554200369, p = 6849785962, h = 7193442167, back = 18237894851, skin = 2, style = "f" }, -- Grey Suit w/ Black Ves + original preppy jean s + Pony Tail - Black + Classic Black Guitar C
		{ s = 15914898611, p = 4628693536, h = 9243992729, face = 6377083048, skin = 3, style = "m" }, -- Realistic Black Tee Sh + nelk boys x champion b + Short and Sleek - Blac + Black RG Glasses
		{ s = 7259341387, p = 6913623080, h = 6343602761, hat = 9057715328, skin = 7, style = "f" }, -- Cute Black Crop Top w  + grey joggers w white s + Long black ponytail w/ + EUREKA TRUCKER CAP -- 
		{ s = 1531835740, p = 129459077, h = 7193451306, hat = 6902079407, skin = 4, style = "m" }, -- Rose Suit Long blazer  + Black Slacks + Curly Afro - Cool Brow + Chunky Headphones
		{ s = 6005589440, p = 13187139016, h = 13856173456, hat = 6774189421, face = 5644766312, skin = 1, style = "f" }, -- Brown Vintage Vest Cro + balenci cargo trousers + Black Hime Short Strai + Black Retro No-Frame S + Backwards  94
		{ s = 16101300711, p = 1502873556, h = 4773873546, waist = 92428968743584, skin = 9, style = "m" }, -- Sae Itoshi Tracksuit U + Straight White Ripped  + Black Low Cut + Black Stylish Leather 
		{ s = 6307069431, p = 8832671770, h = 9244057408, hat = 4966189894, neck = 5355321395, skin = 0, style = "f" }, -- fairy green y2k Cardig + trousers + Top Knot - Blonde + Silver Link Chain + Quality Black Headphon
		{ s = 6692623525, p = 71333900859868, h = 7193444640, neck = 12868986464, skin = 9, style = "f" }, -- Cute Brandy Mellville  + mezzo piano pink cyan  + Pony Tail - Red + Large Dark Scarf
	},
}
