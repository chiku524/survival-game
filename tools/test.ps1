# Runs every self-test and says pass or fail for each.
#
#   tools\test.ps1                 every test
#   tools\test.ps1 items,war       only these
#   tools\test.ps1 -Jobs 1         one at a time (the default is three at once)
#   tools\test.ps1 -Keep           leave each game's output in the temp folder
#
# Each test starts the game with one of its --test- options and reads the
# lines the game prints. A test passes when every line it expects is there,
# the game ended by itself in time, and no script error was reported.
# The exit code is the number of tests that failed.
param(
    [string[]]$Only = @(),
    [int]$Jobs = 3,
    [switch]$Keep
)

$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("survival-tests-" + [System.Diagnostics.Process]::GetCurrentProcess().Id)
New-Item -ItemType Directory -Force $work | Out-Null

# The console build of Godot prints to this window; the plain one does not.
$godot = $null
$onPath = Get-Command godot -ErrorAction SilentlyContinue
if ($onPath) { $godot = $onPath.Source }
foreach ($folder in Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Directory -Filter "GodotEngine.GodotEngine*" -ErrorAction SilentlyContinue) {
    $found = Get-ChildItem $folder.FullName -Filter "Godot_v*_win64_console.exe" | Select-Object -Last 1
    if ($found) { $godot = $found.FullName }
}
if (-not $godot) {
    Write-Host "Godot was not found. Install it with: winget install GodotEngine.GodotEngine"
    exit 1
}

# What each test must print. Each entry is a pattern that some line must match.
# "Pair" tests run a host and a client together; "Client" is what the client
# must print. "Menu" tests never enter a world. A "Crowd" test runs a server
# with nobody at it and that many stand-in players. An "Again" test is run a
# second time on the world the first run left, and must then print those
# lines. A "Fixture" is a saved world to start from. The "Accounts" test runs
# a server that keeps accounts, and stops and starts it between its two runs.
$tests = @(
    @{ Name = "harvest"; Expect = @('TEST harvest: inventory=\{ "Wood": [1-9]') }
    @{ Name = "cheat"; Expect = @('TEST cheat: inventory=\{\s*\} structures=0') }
    @{ Name = "skills"; Expect = @('locked by skill: hardwood=0', 'locked by tool: hardwood=0', 'unlocked: hardwood=[1-9]', 'no furnace: bars=0', 'copper axe: owned=1') }
    @{ Name = "death"; Expect = @('TEST repair: axe_condition=1\.00', 'TEST broke: axe=0', 'TEST fell: seen=1 bodies=1 lying=true on the ground=true', 'TEST fell from a blow: facing it, yaw -1\.57', 'TEST died: .*bags=1 back_at_start=true', 'TEST looted: .*bags=0', 'TEST heavy: .*overloaded=true') }
    @{ Name = "survival"; Expect = @('TEST combat: wolf_alive=false', 'TEST build: structures=12 .*near_fire=true', 'TEST character: day=1 health=[1-9]') }
    @{ Name = "taming"; Expect = @('TEST tame: owner=1 me=1', 'gap_after_follow=\d\.\d ', 'staying=true', 'TEST stays put: pushed=1\d back_gap=[0-6]\.\d') }
    @{ Name = "fishing"; Expect = @('TEST rods: Fishing level 3[5-9]: a plain rod lands tier 1, Copper Rod tier 2, Star Rod tier 3; uses 60, 100, 350', 'TEST fishing: rod=1 can_cast=true', 'TEST catch: .*"Raw Fish": [1-9]', 'TEST wrong key: fishing=0') }
    @{ Name = "bow"; Expect = @('deer_health=0 of', 'TEST hunted: alive=false') }
    @{ Name = "skin"; Expect = @('TEST skinned: gone=true', 'TEST skinned twice: hides=1', 'TEST tanned: .*leather=4', 'TEST pack: owned=1', 'wheel in menu: open=true scroll before=\[0, 0\] after=\[[1-9]') }
    @{ Name = "hold"; Expect = @("TEST empty hands: held=''", "TEST wheel up: held='Bow'", "TEST bow gone: held='' shows 'Spear'") }
    @{ Name = "items"; Expect = @('made by hand: \[1, 1, 1, 1, 1, 1\]', 'at fire and rack: stew=1 dried=1', 'cold x0\.30, guard x0\.15', 'TEST on land: .*thirst=90', 'TEST wounds: 80 -> 100 .*20 -> 90', "TEST torch: shows 'Torch' lit=true", 'TEST knife: blows=1 hides=\d, 1 more than without', 'third person: body=true hand=false', 'first person again: body=false hand=true') }
    @{ Name = "market"; Expect = @("TEST safe: in_town='Southport' health_change=0 structures=0", 'TEST cancelled: .*offers=1', "TEST gear: unused: axes=0 offers=2; worn: axes=1 offers=1 message='Only an unused one can be sold here\. Mend it first'; two, and one breaks: axes=1 worn=false", 'TEST bank: .*banked=\{ "Coins": 8, "Stone Axe": 1 \}', "TEST outside: in_town='' health_change=-") }
    @{ Name = "civ"; Expect = @("TEST banner: \[5, 3, 4\] 'Cross, tower'; corner=336bd8 arm=e5bf26 middle=1e1e23; on the flag=true", "TEST founded: .*land='Player's Hold'", "TEST outpost: .*land_here='Northwatch'", 'TEST lapsed: unpaid=2 lapsed=true', 'TEST paid late: .*unpaid=0', 'TEST hall down: civs=0 my_civ=0') }
    @{ Name = "settings"; Expect = @("TEST keys: G is 'use', E is 'take_apart', X is ''", 'TEST help: G: use', 'TEST closed: menu_open=false settings_visible=false', 'TEST esc menu: menu=true controls=true then open=false') }
    @{ Name = "speed"; Expect = @('TEST walked: ', 'TEST jumped 70 m: ') }
    @{ Name = "lan"; Menu = $true; Expect = @('TEST lan: listening=(true|false)') }
    @{ Name = "prices"; Expect = @("TEST before: history of Stone=\[\] words='Not sold between players in the last 14 days\.' list=''", 'TEST sold: stone 50, coins 4723; history of Stone=\[\[5, 4, 4, 4, 10\], \[4, 5, 6, 6, 10\], \[2, 3, 3, 3, 20\], \[0, 7, 9, 7, 10\]\]; book stone=\{ "last": 9, "trend": 1 \} wood=\{ "last": 3, "trend": -1 \}', "TEST words: 'In 14 days: 50 sold, for 3 to 9 each\. / Today: 10 sold, for 7 to 9, 7 on average\.'; in the list stone 'you have 50   last 9, rising', wood 'you have 15   last 3, falling'; chart rows 4 over 14 days", "TEST picked: Wood=\[\[1, 5, 5, 5, 6\], \[0, 3, 3, 3, 6\]\] 'In 14 days: 12 sold, for 3 to 5 each\. / Today: 6 sold, for 3 each\.'; then Iron Bar=\[\] 'Not sold between players in the last 14 days\.'", "TEST later: after 16 days \[\[13, 3, 3, 3, 20\], \[11, 7, 9, 7, 10\]\]; after 30 \[\] 'Not sold between players in the last 14 days\.', last still 9; a sale then \[\[0, 8, 8, 8, 1\]\], kept on the server 1", 'TEST refused: for coins and from 16 m off the answer was \["nothing"\]; saved and read the same=true') }
    @{ Name = "party"; Pair = $true; Expect = @("TEST friends: first 'Nobody called nobody at all is here'; now \[\[true, `"in Southport, beside you`", false\]\]; message 'You and .+ are now friends'", "TEST party: asked ''; with \[\[true, `"in Southport, beside you`"\]\]; friend row says in party=true; message '.+ has joined the party'; on the server \[2\]", "TEST shared: of 100 Hunting, 100 Crafting and 1 Combat the earner has 100, 100, 1 and the other 30, 0, 0; the other's hunt has 1 of 3", "TEST apart: the other has Hunting 30, hunt 1 of 3; they are 'in .+, 12\d m east'; on the map 12\d m off, shown as 6", "TEST parted: heard 'Party: Are you there\?'; then 'The party is over'; party \[\] 'You are in no party to speak to'; friends \[\]; message '.+ is no longer your friend'; on the server parties 0, shown on the map \[\]"); Client = @("TEST friends: first '.+ asks to be your friend\. /friend .+ agrees' in the window \[`".+`"\] open=true ''; now \[\[true, `"in Southport, beside you`", false\]\]; message 'You and .+ are now friends'", "TEST party: asked '.+ asks you to join their party\. /join agrees' and in the window '.+'; with \[\[true, `"in Southport, beside you`"\]\]; friend row says in party=true; message '.+ has joined the party'", "TEST shared: this game was told of Hunting 30, Crafting 0", "TEST apart: the other is 'in Southport, 12\d m west'; on the map 12\d m off, shown as 6", "TEST parted: heard 'Party: Are you there\?'; then 'You have left the party'; party \[\] ''; friends \[\]; shown on the map \[\]") }
    @{ Name = "works"; Pair = $true; Expect = @("TEST staked: 'Staked out\. It needs 120 stone, 20 wood: anyone of Northwatch can bring it'; needs \{ `"Stone`": 120, `"Wood`": 20 \}; wood left 156; prompt 'Rampart of Northwatch, 0% raised", "TEST raised: it needed \{ `"Stone`": 70, `"Wood`": 20 \}; a forge at level 1 'A great forge needs a civilization of level 2'; now \[`"rampart`", `"townhall`"\]; health 4000; civilization's points 140; stone left 330", 'TEST line: on the end 6\.0 m along, turned 0\.00, joined true; a corner -3\.0 m along and 3\.0 across, turned 1\.57; 9 m off joined false', "TEST gate: on top of the rampart 'A work stands there already'; now \[`"gate`", `"rampart`", `"townhall`"\]; level 2; '.+ laid the last of a gate: it stands'", 'TEST opened: way through blocked when shut true, when open false; open=true leaves swung true', "TEST forge: '.*'; iron bars from one smelting with no coal 2; a metal tool there: ''; prompt 'Great forge", 'TEST many sites: \["Staked out\. It needs 120 s", "Staked out\. It needs 120 s", "Staked out\. It needs 120 s", "Finish one of the 3 works "\]; now \["forge", "gate", "rampart", "rampartsite", "rampartsite", "rampartsite", "townhall"\]', 'TEST taken apart: it needed \{ "Stone": 80, "Wood": 20 \}; back came \{ "Stone": 20, "Wood": [23] \}; way through the shut gate blocked true'); Client = @("TEST whose: a member reads 'Rampart of Northwatch'", "TEST whose gate: 'Gate of Northwatch'", "TEST staking: off the land 'A civilization's works can only be raised on its own land'; a member 'Only officers can stake out a work'; sites 0", "TEST first hands: 'You add 50 stone\. The rampart still needs 70 stone, 20 wood'; needs \{ `"Stone`": 70, `"Wood`": 20 \}; 36% raised, stonework 1\.35 m", "TEST seen by the other: \[(`"gate(site)?`", )?`"rampart`", `"townhall`"\]; heard '.+ laid the last of a (rampart|gate): it stands'", 'TEST member at the gate: it was open=true, now open=false; forge standing true', "TEST a stranger: gate open=false then false '.+'; at a site 'Only the people of Northwatch can work on this'; iron bars kept 3") }
    @{ Name = "ranks"; Pair = $true; Expect = @("TEST asked: message='You invited .+\. The invitation lasts 3 days' still to ask 0", 'TEST to ask again: 1', 'TEST ledger: \["Player took 30", "Player took 20", "Player took 230"\]', "TEST kept: locked=true message='This chest is now kept for the officers and leader of Northwatch'", "TEST the leader: treasury 250, upkeep 20, may take 230; took 230; one more 'The treasury has 20 coins and keeps 20 for its next upkeep'; gave back 300 and treasury 320, points 300 to 320"); Client = @('TEST banded: true', 'TEST banner seen: an officer sees it=true and its choices=false', 'TEST invited: \[\[1, "Northwatch", 72\]\]', "TEST run out: shown after four days \[\]; my_civ=0 message='You have no invitation to Northwatch, or it has run out\. Ask for another'", 'TEST joined: my_civ=1 rank=0', "TEST a member: chest 'This chest is kept for the officers of Northwatch' open=false; unlocking it 'Only the leader and officers can do that'; coins 'Only the leader and officers can take coins from the treasury' have 0; prompt '\[E\] Open chest \(kept for officers\)", "TEST an officer: chest open=true; may take 50; coins 30 then 50 then 50; message='An officer can take 50 coins a day, and you have taken them'; may take now 0") }
    @{ Name = "siege"; Pair = $true; Expect = @("TEST captured: sound 'This battering ram belongs to .+\. Beaten below a third of its strength, it could be taken' in hand=false; beaten down mine=true in hand=true", "TEST not theirs: 'This battering ram belongs to .+' in hand=-1", 'TEST rammed: the ram is \d\.\d m from the hall; hall=2200 of 2500', 'TEST struck by hand: ram=[45]\d\d of 600; the client let go=true solid=true', 'TEST landed: hall=2080 of 2500'); Client = @('TEST ring: shown=true, \d+ m from the catapult', "TEST no civilization: 'Siege engines are built by a civilization' engines=\[\]", "TEST built: engines=\[`"catapult`", `"ram`"\] hardwood=10 whose=true prompt='Battering Ram of .+ \| \[E\] Take its shafts and wheel it'", 'TEST in hand: true holder=true solid=false', "TEST no war: the ram is outside their land, \d+ m from where it was built; in hand=-1; message='You are not at war with .+: it stays off their land'", "TEST at war: relation='AT WAR'", 'TEST rammed: the ram is \d\.\d m from the hall; hall=2200 of 2500', "TEST thrown: from \d+ m; stone=114; again at once '(Its arm is still being wound back|.+ has captured your battering ram)'; in hand=true", 'TEST landed: hall=2080 of 2500', 'TEST taken apart: engines=\["ram"\] hardwood [23]0 more') }
    @{ Name = "trade"; Pair = $true; Expect = @('TEST exchange: .*history of Stone=\[\[0, 4, 4, 4, 6\]\]', 'TEST traded: .*"Wood": 5.*trade_open=false'); Client = @('TEST exchange: .*history of Stone=\[\[0, 4, 4, 4, 6\]\]', 'TEST traded: .*"Stone": 26.*trade_open=false') }
    @{ Name = "talk"; Pair = $true; Expect = @('TEST aloud: heard=\["Near Ansel: Hello there"\]', 'TEST channels: heard=\["Civ : Bryn has joined Northwatch", "Civ : Your civilization is now called Northwatch", "Civ Ansel: Council at dusk", "World Bryn: Good day, world"\]', "TEST tell: heard=\[`"Tell to Bryn: A quiet word`"\]; to nobody 'Type /tell, the name of somebody who is here, and the words'", "TEST read back: a page up shows '\[World\] back 5' to '7 newer below\. Page Down' in 9 rows; a new line leaves '\[World\] back 5' first; back down ends with '\[World\] newer' at 0", "TEST spoken: over the other's head 'On my way' shown=true", 'TEST spoken later: shown=false', 'TEST muted: heard=\["Civ Ansel: Or this", "Near Ansel: Can you hear me", "World Ansel: Or now"\] muted by the other=1', 'TEST long: 300 letters came to 120', 'TEST fast: heard 5 of 8', "TEST typed: box open=true typed='hi' box open after=false heard='hi'"); Client = @("TEST aloud: heard=\[`"Near Ansel: Hello there`"\] message='You belong to no civilization to speak to'", 'TEST channels: heard=\["Civ : Bryn has joined Northwatch", "Civ Ansel: Council at dusk", "World Bryn: Good day, world"\]', 'TEST told: Tell Ansel: A quiet word', "TEST spoken: over the other's head 'Meet me at the hall' shown=true", 'TEST spoken later: shown=false', "TEST muted: heard=\[\] message='You will not hear Ansel any more\. /unmute Ansel undoes it' then 'Muted: Ansel'", "TEST unmuted: heard=\[`"Near Ansel: Back again`"\] message='You can hear Ansel again' then 'Nobody called Nobody is here'", 'TEST far: 180 m apart, heard=\["World Ansel: Come back"\]', "TEST fast: message='You are talking too fast\. Wait a moment'", "TEST word: Server 'The server stops soon' shown=8") }
    @{ Name = "civs"; Pair = $true; Expect = @('TEST together: my_civ=1 rank=2', "TEST allied: relations=\{ `"1:2`": `"ally`" \}", 'TEST war: .*founded too recently'); Client = @('TEST together: my_civ=1 rank=1', 'TEST second town: .*civs=2 my_civ=2', "TEST kept out: built=0 .*chest_open=false") }
    @{ Name = "war"; Pair = $true; Expect = @("TEST unbedded: bed=false; wakes \d{2,} m from the hall, in the town '\w+'", 'TEST not counted: taken=\[true, true\]; counted for the victor 0 of 2; told as \[true, true\]', 'TEST newcomer: message=.*cannot be attacked yet', 'TEST siege: hall=\d+ of 2500', "TEST flown: by another '.+'; by itself ''; another colour ''; plain ''", 'TEST taken: outposts=2; the land at the hall is .Player.s Hold 2. and at the outpost .Player.s Hold 2.; halls=1', 'TEST history: \["Player founded .+", "Player founded .+", ".+ declared war on .+", ".+ has fallen to .+"\]; standing \[\[".+", 1\]\]', 'TEST fallen: .*my_civ=0'); Client = @('TEST blocked: health_change=-?\d .*\(blocked\)', 'TEST arrow: health_change=-', 'TEST taken: outposts=2; the land at the hall is .Player.s Hold 2. and at the outpost .Player.s Hold 2.; halls=1', 'TEST history: \["Player founded .+", "Player founded .+", ".+ declared war on .+", ".+ has fallen to .+"\]; standing \[\[".+", 1\]\]', 'TEST fallen: .*my_civ=2') }
    @{ Name = "far"; Pair = $true; Expect = @('TEST near: other_seen=true', 'TEST far: apart=[2-9]\d\d other_seen=true', 'TEST back: apart=\d other_seen=true'); Client = @('TEST near: other_seen=true', 'TEST far: apart=[2-9]\d\d other_seen=false animals_seen=\d+ of 1044 furthest=1?\d?\d m', 'TEST back: apart=\d other_seen=true') }
    @{ Name = "pieces"; Pair = $true; Expect = @('TEST cut: near=3 far=2 of 4, [5-9]\d\d m apart'); Client = @('TEST told: near=3 near_shown=3 far_known=false far_made=false', 'TEST arrived: far=2 far_shown=2 near_made=false', 'TEST back: far_made=false near_made=true') }
    @{ Name = "moves"; Pair = $true; Expect = @('TEST built: pieces=2', 'TEST put back: speed=[1-9]\d* air=[1-9]\d* wall=[1-9]\d* ground=0'); Client = @('TEST honest: put_back=0, 0\.\d m', 'TEST wall: side=south put_back=[1-9]', 'TEST fast: went (\d|1[0-4]) m of 75, put_back=[1-9]', 'TEST flew: height=0 put_back=[1-9]', 'TEST fell: health_change=-[34]\d height=0', 'TEST ran: [3-9]\d m out, put_back=0', 'TEST deck: above_it=0\.0 over_ground=1\.\d, then off it: over_ground=0\.\d put_back=0', 'TEST hill: slope=\d\.\d\d went down \d+ m, put_back=0') }
    @{ Name = "animals"; Expect = @('TEST regions: hare=120 bear=50 ram=70 elk=60 snowcat=30 .*astray=0 of 1044 animals', 'TEST ram at a distance: .*health_change=0 charging=false', "TEST ram too close: health_change=-[1-9].*A \w* ?ram attacks you", 'TEST bear: .*drew_back_ms=([5-9]\d\d) windup=0\.70 .*health_change=-[1-9]', 'TEST snowcat by day: .*hour=12 health_change=-[1-9]', 'TEST hare: .*alive=false .*"Raw Meat": [1-9]') }
    @{ Name = "pack"; Expect = @("TEST empty key: held='' message='Nothing is on key 1", 'TEST keys filled: \["Copper Sword", "Spear", "Stone Axe", "Iron Pickaxe", "Bow", "Torch", "", ""\]', "TEST key 3: held='Stone Axe' shows 'Stone Axe', pressed again held='' shows 'Copper Sword'", "TEST put on keys: key7='Berries' key8='' message='Wood is only carried", 'TEST eating: key 7 left berries=7 stew=2, the eat key left berries=7 stew=2 pike=0', 'TEST dressing: health=6[5-9] bandages=1 salve=1', "TEST screen: open=true squares=30 of 30 things, first='Copper Sword' last='Wood'", '"insulation": "Fur Coat", "block": "Wooden Shield"', "TEST chosen: name='Copper Sword' button='Hold'", "TEST keys pressed: key6='Salve' closed=true reopened=true mouse_caught=true held='Copper Sword'", "TEST replaced: key1 was 'Copper Sword x0', now 'Iron Sword'") }
    @{ Name = "farm"; Expect = @('TEST seeds: after two pickings 0, after three 1', "TEST built: plots=2 wood_left=0 prompt='\[E\] Plant seeds'", "TEST planted: planted=true seeds=0 prompt='\[E\] Water it", "TEST no seeds: planted=false message='You need seeds", 'TEST dry half day: growth=0\.10 stage=1; watered: wet=true full=0 empty=1', 'TEST wet half day: growth=0\.35 stage=2', 'TEST then a day and a half: growth=0\.80 wet=false; half a day of rain: growth=1\.00 wet=true stage=4', 'TEST harvest: squash=4 seeds=2 planted=false', 'TEST eaten: squash=3') }
    @{ Name = "meals"; Expect = @("TEST table: built=true; cooked meat fills 40, at a table 50 message='You eat cooked meat at the table'; stew there lasts 37[45]: 'You eat stew at the table: for 6\.3 minutes ", 'TEST cooked: without a fire 0; at one \[1, 1, 1, 1\]; left meat=0 squash=0 berries=1', "TEST eat key: berries=0 dishes=4 meal=''", "TEST stew: meal='warm' left=300 message='You eat stew: for 5 minutes the cold bites half as hard' cold in ten seconds 4\.0, with stew 2\.0", 'TEST baked squash: .* times 1\.[3-6]', "TEST hearty roast: meal='carry' carry 105, before it 80; the server agrees=true", "TEST worn off: meal='' carry 80 message='The good of your meal has worn off'", "TEST died: meal before='warm' after=''") }
    @{ Name = "places"; Expect = @('TEST places: 20; by region \[4, 4, 4, 4, 4\]; kinds \{ "camp": 5, "ruin": 5, "wreck": 5, "hollow": 5 \}; misplaced 0; wrecks on a shore 5; nearest two 1[1-9]\d m apart; nearest to a town [7-9]\d', "TEST search: Oldwall: 'Oldwall, a ruin' aimed=true prompt='\[E\] Search the strongbox' got=\{ `"Wood`": 10, `"Stone`": 17, `"Coins`": 30, `"Old Compass`": 1 \} message='Under everything else in the strongbox at Oldwall: old compass' prompt after='\[E\] Read what is written here' on the map=true; again and from afar: coins=30 message='You have already searched here' found=\[`"Oldwall`"\]; building there: pieces=0 message='Nothing can be built at Oldwall'; clock='Oldwall'", 'TEST leads: growing through them 0; a newcomer has heard of \["Oldwall"\], the nearest=true; north of here is north, east east, south-west south-west', "TEST note: open=true title='Oldwall' text='A stone by the door .+ A note in the strongbox tells of The Heron, a wreck to the south-east\. It is marked on your map\.'; known=\[`"Oldwall`", `"The Heron`"\], nearer ones passed over 0, on the map: searched=true lead=true outline only=true; read again: open=true lead told again=false", "TEST second: theirs: coins=30 stone=12 found=\[`"Oldwall`"\] message='You search the strongbox at Oldwall'; the first still has coins=30 found=\[`"Oldwall`"\]", 'TEST walked up: Tinker.s Rest known=true outline on the map=true; one claimed from afar known=false') }
    @{ Name = "spend"; Expect = @('TEST prices: a stone axe half worn \d+, nearly gone \d+, new 0; an iron pickaxe half worn \d+; a torch 0; a pearl 0', "TEST smith: prompt='\[E\] Have the smith mend your things' open=true title='The smith of Southport' rows=\[`"Mend your stone axe/\d+/Mend/60 of 120 uses left`", `"Mend your iron pickaxe/\d+/Mend/1 of 320 uses left`", `"Mend everything/\d+/Mend all/`"\]", "TEST mended: with 2 coins 'Mending that costs \d+ coins\. You have 2'; with 500 'The smith mends your stone axe for \d+ coins' coins to 49\d, axe as new and pickaxe not=true; all 'The smith mends 2 things for \d+ coins' coins to \d+, nothing worn=true, rows left 0; from 14 m off coins 0", "TEST box: offered 'In it: 0 of 1000 by weight\. A second box doubles the room: 120 coins for 7 days\. \[Rent\]'; one box took 999 by weight; renting 'The second box is yours for 7 days' coins 300 to 180; two took 1500; then 'In it: 1500 of 2000 by weight\. The second box is paid for 7 more days\.'", "TEST lapsed: eight days on 'In it: 1500 of 1000 by weight\. The rent on the second box has run out\. .+ \[Rent it again\]'; one more stone 'There is no room for that'; ten taken out, carrying 15; paid ahead 4 times for 480 coins, then 'The second box is paid for 28 days already'", "TEST carter: prompt='\[E\] Ride to another town' title='The carter of Southport' rows=\[`"Eastwick, \d+ m south-east/\d+//You have not been there`", .+`"Highwatch, \d+ m north/\d+//You have not been there`"\]; been to \[`"Southport`"\]", "TEST rode: unknown town 'The carter takes nobody to a town they have not walked to'; with 5 coins 'The ride to Westmere costs (\d+) coins\. You have 5'; with 500 'The carter sets you down in Westmere', now in 'Westmere', \d+ m from where they were, fare \1 of \1, panel open=false, put back 0 times; to Highwatch would be \d+", 'TEST walked: been to \["Southport", "Westmere", "Eastwick"\]; from Eastwick the carter goes to \["Southport", "Westmere"\]') }
    @{ Name = "ride"; Pair = $true; Expect = @("TEST seen: the other is in 'Westmere' with (\d+) coins, an axe worn=false, a box paid for 7 days"); Client = @("TEST smith: title='The smith of Southport' rows=1 message='The smith mends your stone axe for \d+ coins' worn after=false rows after=0", "TEST box: offered 'In it: 0 of 1000 by weight\. A second box doubles the room: 120 coins for 7 days\.'; message 'The second box is yours for 7 days'; then 'In it: 0 of 2000 by weight\. The second box is paid for 7 more days\.'", "TEST rode: could ride to \[`"Westmere`"\]; now in 'Westmere'; coins \d+; panel open=false; put back 0 times") }
    @{ Name = "jobs"; Expect = @('TEST board: Southport today \["Bring \d+ \w[\w ]* for \d+", "Bring \d+ \w[\w ]* for \d+", "Kill \d \w+ for \d+"\]; asked again the same=true; tomorrow the same=false; at Redgate .+; every town.s on twenty days sound=true', "TEST read: prompt='\[E\] Read the notice board' open=true title='Notice board of Southport' rows=\[`"Bring .+/Hand in/You have 0`", `"Bring .+/Hand in/You have 0`", `"Kill .+/Take/`"\]", "TEST brought: with none 'Southport wants \d+ .+\. You have 0'; with enough 'Southport pays you (\d+) coins' coins 5 to \d+, 3 left; again 'Southport has paid you for that already' coins \d+", "TEST hunted: took 'Kill .+\. Come back here to be paid'; too soon '0 of \d so far'; a hare counts=false; after the last 'That is the last of them\. The board at Southport will pay you'; the row then 'Collect/Done'; paid from 14 m off 0, at the board (\d+) of \1, message 'Southport pays you \d+ coins'", "TEST next days: after taking four more hunts, in hand 3, the last answer 'You have 3 hunts in hand already\. Finish one first'; rows on the board 6, of them from earlier days 3; today.s first job open again=true") }
    @{ Name = "town"; Expect = @('TEST walls: 9 towns; stopped at the wall 72 of 72 times; gateways clear 36 of 36; places to stand that are taken 0', 'TEST people: in each town \[8, 8, 8, 8, 8, 8, 8, 8, 8\]; all named apart and with something to say=true', 'TEST bare: in the square=true under the wall=true on the road out=true beside the road=false far off=false', "TEST spoken to: prompt='\[E\] Talk to \w+' says 'Bring what you have to the stall\. .+' then something else=true; among what was said 2, from \w+; they look at the player=true") }
    @{ Name = "finds"; Expect = @('TEST found only: 7 things, recipes that make one \[\], without a picture \[\], worth \[150, 250, 400, 600, 900, 60, 140\]', "TEST relics: for 'Player' 4 of 20 strongboxes hold one, by region \[1, 1, 1, 0, 1\]; for another name 5, the same ones=false; asked twice the same=true", "TEST searched: one that holds, region 1: \[`"Old Compass`"\] message='Under everything else in the strongbox at Oldwall: old compass'; one that does not, region 1: \[\] message='You search the strongbox at ", 'TEST relics at work: squares of the map uncovered at a stand 3\d without a compass and 1[3-6]\d with; rain costs 0\.45 a second without an ember stone and -1\.20 with; carrying 80 and 100 with a star shard; animals notice from 67% as far with a charm, 100% for nobody', "TEST luck: a blow of the pickaxe gives 4 stone, 5 with a lodestone; with no luck 0 gems, with luck 1 message='\+4 Stone,  \+1 Uncut Gem'; a catch with no luck 0 pearls, with luck 1 message='There is a pearl in it'") }
    @{ Name = "kinds"; Expect = @('TEST herds: deer 52 of 5, rams 18 of 4, elk 15 of 4, wolf packs 60 of 3; furthest from its leader 1?\d m; each shares its ground=true; dens: wolves 60 bears 50', 'TEST together: watched from 62 m, a stray (2\d|3[01]) m from its leader is back within 12 m=true', 'TEST bolt: the player ran at one deer and [45] of 5 ran', 'TEST bear: asleep by day=false in winter=true by night=true; it goes 30 m from its den by day and 4 by night; a player standing still 3 m off at night is left alone=true \(health lost 0\); at noon it goes for them=true', "TEST tracks: wolves go 35 m from the den by day and 90 by night; 6\d\d lots of tracks, of \[`"Bear`", `"Deer`", `"Elk`", `"Ram`", `"Wolf`"\]; every lot points nearer home=true; the wolves' trail has [1-5], the first 'Wolf tracks\. They lead ") }
    @{ Name = "weather"; Expect = @('TEST seasons: day 0 Spring, snow from region 5 up; day 4 Spring, snow from region 5 up; day 5 Summer, snow from region 5 up; day 10 Autumn, snow from region 4 up; day 15 Winter, snow from region 3 up; day 19 Winter, snow from region 3 up; day 20 Spring', 'TEST cold a second: meadows in spring \(snow=false\): clear -1\.20, falling 0\.45, storm 0\.70; meadows in winter \(snow=false\): clear -1\.20, falling 0\.45, storm 0\.70; red hills in spring \(snow=false\): clear -1\.20, falling 0\.45, storm 0\.70; red hills in winter \(snow=true\): clear 0\.15, falling 0\.45, storm 1\.05; a night in the meadows by season \["0\.40", "0\.20", "0\.40", "0\.60"\]', "TEST storm: roof over them \[false, true\]; the open fire lit=false after a few tries, the roofed one lit=true; fire near the open one=false near the roofed one=true; prompt '\[E\] Relight the fire \(1 wood\)'", "TEST relit: in the storm 'The storm will not let it catch\. It needs a roof over it'; with no wood 'You need a piece of wood to relight it'; with wood 'The fire catches' lit=true wood left 2", 'TEST fog: animals see 50% as far') }
    @{ Name = "raft"; Expect = @("TEST raft made: without a workbench 'Needs a workbench close by'; rafts=1 weight 10; left \{ `"Wood`": 28, `"Stone`": 18, `"Fiber`": 0, `"Raft`": 1 \}", 'TEST afloat: swimming: aboard=false on the server=false feet -1\.\d m above the water, (9|1[0-2])\.\d m in 4 s, overloaded=false, warmth lost=true; with a raft and 80 stone: aboard=true on the server=true feet 0\.[01] m above the water, 2[0-5]\.\d m in 4 s, overloaded=true, warmth lost=false; steps the server would refuse: 0', 'TEST ashore: aboard=false raft shown=false overloaded=true; a bite from a raft comes in 60% of the time') }
    @{ Name = "chart"; Expect = @('TEST uncover: squares 32 m wide; at the start 1[2-6]\d of 6400 seen, home=true there=false; after going there: there=true on the server=true, [2-4]\d more seen; versions agree=true', "TEST marks: \[`"The good fishing`", `"A name that is far t`", `"Marker`"\]; filled to 12 message='You have 12 markers\. Right-click one on the map to take it off'; one taken off: 11, second is now 'Marker'", 'TEST bed and bag: bed before=false after=true at the bed=true; bags of mine on the map 1, (5\d|6\d) m from where I woke') }
    @{ Name = "gather"; Expect = @('TEST only there: Coal in \[4\]; Fireroot in \[3\]; Flint in \[2\]; Frostbloom in \[5\]; Moorflax in \[4\]; Mushrooms in \[2\]; Salt in \[3\]; of bushes outside the first region (3[5-9]|4[0-5])%, of plain rocks in the middle three (3[5-9]|4\d)%', "TEST picked: Coal=2, Fireroot=3, Flint=2, prompt '\[E\] Mine flint / Found only in this region', Frostbloom=3, Moorflax=3, Mushrooms=3, prompt '', Salt=2; coal with a pickaxe=4; berries=0 stone=0", 'TEST made: Copper Bar=3, Coal=0, Arrow=15, Flint=0, Salted Meat=2, Mushroom Soup=1, Fireroot Stew=1, Bloom Tea=1, Poultice=1, Berries=0', "TEST used: health 10 to 100, poultices left 0; after the stew meal='warm' for (59\d|600) s; worth \[5, 20, 80, 1\]; pictures missing \[\]") }
    @{ Name = "wilds"; Expect = @("TEST room: before 'You have 1 of your 3 pieces standing in the wilds, and can build 2 more\. .+'; when full 'You have 3 of your 3 pieces standing in the wilds, and can build no more there\.", "TEST chest owner: mine: title='Your chest' holds=\{ `"Wood`": 5 \}; another's: open=false holds=\{ `"Wood`": 5 \} message='This chest belongs to Brannoch'; taking it apart empty: there=true message='This chest belongs to Brannoch'", "TEST chest shared: open=true title='Brannoch's chest'", 'TEST wild limit: at level 1 60; with room for two: signs=2 \["You can build 1 more piece in the wilds", "That is the last piece you can build in the wilds", "You have built your \d+ pieces in the wilds\. Take some apart, or build on a civilization.+s land"\]; one taken apart and built again: signs=2 built=3; at level 1[1-9] [89]\d') }
    @{ Name = "house"; Expect = @("TEST report: 'Reported to whoever runs this world\. .+'; again 'You have already reported that sign'; listed '1 reported\. \d+ by Someone, reported by Player \(a test\): Tools and nails, the lon.+'; once wiped 'No sign stands reported\.'; with nothing written 'Stand beside the sign you mean", "TEST signs: listed '1 written, the latest last\. \d+ by Someone: Tools and nails, '; wiped '1 sign blanked\.' and it reads ''; again 'No written sign has the number \d+\.'; players '1 playing: Player \(here\)'", 'TEST rebuilt teaches nothing: a sign 10; after taking it apart the next 0; the one after 10', 'TEST history window: open=true told=true; shut=true; the key is Y', "TEST mended all: \d+ weathered; with 2 wood '.+' leaving \d+; with plenty 'Mended 3 pieces; 1 more needs materials you do not carry' leaving 1; again 'You do not carry what the weathered piece here needs'", 'TEST skill: one floor gives 10; stone at level 1: ok=false pieces=1 message=You need Building level 8 for this; wheel from wall: doorway, roof; levels: window 3 door 3 stairs 5 stone 8 iron door 12', 'TEST weather: after 10 days wood wall 0\.25 sound 300 of 400 costs 1 Wood stains 5; stone wall 0\.05; mended: 0\.00 wood_spent=1 stains 0 message=Mended: it is as good as new', 'TEST rebuilt: after 40 days door 0\.50 stains 10 costs 2 Wood, 1 Fiber; then it is irondoor locked=true mine=true iron_spent=3 wood_change=1 weathered=0\.00 doors=1', 'TEST nothing to do: stone wall after 40 days 0.00: Mended: it is as good as new; the new iron door: There is nothing to mend', "TEST sign: text='Tools and nails, the lon' shown='Tools and nails, the lon' letters=24 prompt=\[E\] Write on the sign; a stranger: text='Tools and nails, the lon' message=Only whoever put it up can write on this sign", 'TEST taking apart: a stone wall gave 20; wood back from a wall at level 12: 3; from a floor at level 1: 2', 'TEST walls: stone wall on the west edge=true ok=true; pieces=4; health wood 400 stone 1200 iron door 1500', 'TEST door fits: in a wall: A door hangs in a doorway; doors=1 iron_bars_left=3', 'TEST floor above: over the room=true up=3\.0 ok=true; with nothing under it ok=false: A floor up there needs a wall under it or a floor beside it; over the stairs: The stairs come up here', 'TEST wall above: up=3\.0 ok=true level_still=true pieces=9', 'TEST stairs: climbed=[23]\.\d over_the_room=true on_floor=true', 'TEST door: open=true moved=0\.[5-9] prompt=\[E\] Shut the door   \[R\] Lock; then shut and locked: open=false locked=true message=Locked: it opens only for you', 'TEST stranger: open=false: The door is locked; locked=true: Only whoever built it can lock this door', 'TEST doorway: still_there=true message=Take the door out first') }
    @{ Name = "windup"; Pair = $true; Expect = @('TEST drawn back: harm at_once=0 after_a_quarter_second=-?0 after_it_landed=1[2-5]', 'TEST stepped away: harm=-?[0-2]$', 'TEST cut short: my_health_change=-(2\d|3\d) harm=-?[0-2] blows_waiting=0'); Client = @('TEST seen: drawn_back=true before_the_blow=true health_change=-1[2-5]') }
    @{ Name = "warpets"; Pair = $true; Expect = @('TEST before the war: boar_health=50 of 50 gap_to_other=\d$', "TEST struck back: boar_alive=false tame=false message='Your boar was killed by "); Client = @("TEST before the war: health_change=[01] foe=false label='.+s boar'", "TEST in the war: relation='AT WAR' health_change=-[1-9]\d* message='.+s boar attacks you' foe=true", 'TEST killed: boar_alive=false tame=false meat=[1-9]') }
    @{ Name = "hunt"; Pair = $true; Expect = @('TEST alone: from 1000 to 1\d\d\d in eight seconds, facing=true', "TEST together: dead=true seconds=\d+ tusks=1 message='Old Tusk has fallen to .+ and .+'"); Client = @("TEST helper: tusks=1 turned=false message='Old Tusk has fallen to .+ and .+'") }
    @{ Name = "beasts"; Expect = @('TEST beasts: Old Tusk in Deepwood 6000; The Red Mother in Red Hills 8000; Grey Horn in Ironmoor 10000; The Pale Hunter in Starfall Peaks 13000 near_a_town=0', 'TEST pets: would_fight=false', "TEST struck: health_change=-[1-9].*message='Old Tusk strikes you' windup=0\.9", "TEST from in front: facing=true counted=13 of 52 message='Its hide turns your blow", 'TEST from behind: facing=false left_of_52=52, in front 13', 'TEST mends in a fight: gained=([6-9]\d|1[0-2]\d)$', 'TEST mends left alone: gained=([3-9]\d\d|[1-9]\d{3})', "TEST fallen: alive=false tusks=1 meat=1[2-9] back_in=1[78]\d\d message='Old Tusk has fallen to ", 'TEST made: .*"Tusk Knife": 1.*mend_cost=\{ "Hardwood": 1, "Leather": 1 \}') }
    @{ Name = "night"; Expect = @("TEST shadowcat: name='\w* ?[Ss]hadowcat'", 'TEST hunted in the dark: health_change=-[1-9]', 'TEST fed: .*meat=3 tame=false', 'TEST first light: gone=true seen=false', 'TEST by day: still_gone=true', 'TEST after dark: back=true far=true') }
    @{ Name = "torch"; Expect = @('TEST torch lit beside a wolf: lit=true health_change=\d ', "TEST torch out: torches=0 held='' message='Your torch has burned out'", 'TEST wolf in the dark: health_change=-[1-9]') }
    @{ Name = "blows"; Expect = @('TEST draws back: rearing=true', 'TEST strikes: health_change=-[1-9]', 'TEST stepped away: rearing=true health_change=(-0|\d)', 'TEST flinches: reeling=true') }
    @{ Name = "weapons"; Pair = $true; Expect = @('flurry with Copper Sword: uses=195 of 200', 'guard seen before Copper Sword: true', 'guard seen before Copper Axe: true', 'guard seen after it dropped, before Copper Sword: false', 'flurry with Copper Axe: uses=197 of 200', 'TEST thrown: spears=0 bags=1', 'TEST taken back: spears=1 uses=196 bags=0', "throw a sword: message='You need a spear.*swords=1", 'thrown level: fell=(\d|1\d)\.\d m off, spears=0'); Client = @('guard against Copper Sword: .*shield_uses=149 .*\(blocked\)', 'guard against Copper Axe: .*shield_uses=146 .*\(blocked\)', 'five and a half metres with Copper Sword: health_change=[012]$', 'five and a half metres with Copper Spear: health_change=-[4-9]', 'spear thrown at me: health_change=-[4-9]', 'TEST staggered: times=10') }
    @{ Name = "realwar"; Pair = $true; Expect = @('TEST real evening: hall=2482', 'TEST real next day: hall=2500', 'TEST real upkeep: message=.*paid \d+ coins in upkeep.* due=7'); Client = @('TEST real new town: message=.*founded too recently', "TEST real declared: real=true relation='war begins in 24 h' message='.*Fighting begins in 24 hours", "TEST real morning: relation='AT WAR' hall=2500 message='Buildings can only be broken between 19:00 and 22:00 by the server's clock, which says 11:0\d'", 'TEST real evening: hall=2482', 'TEST real next day: hall=2500', 'TEST real truce: message=.*truce with .* for 3 more days') }
    @{ Name = "saving"; Expect = @('TEST saved: parts=[5-9] files=[56] written_again_at_once=0 after_one_cut=\["animals", "chars-\d+", "grown-\d+", "world"\] backup_in_turn=([56]) of \1 files backups=2'); Again = @("TEST sign loaded: 'Seeds' shown='Seeds'", "TEST site loaded: needs \{ `"Stone`": 77, `"Wood`": 20 \}, 31% raised, stonework shown true", 'TEST gate loaded: open=true swung=true', 'TEST door loaded: open=true locked=true swung=true', 'TEST plot loaded: planted=true growth=0\.50 wet=1[12]\d stage=2', 'TEST loaded: structures=true inventory=true stock=true day_time=true chest=true place=true backups=3') }
    @{ Name = "oldsave"; Fixture = "tools\fixtures\old-world.sav"; Expect = @('Loaded the saved world from its old single file: day 1, 12 buildings', 'TEST old save: structures=12 wood=21 parts=5 old_file=false kept_as_old=true') }
    @{ Name = "accounts"; Pair = $true; Accounts = $true; Expect = @('Robin is a new account'); Client = @("TEST accounts: new=true twin='Robin is already playing' wrong='Wrong password' back=true wood=7 short='A name here ' no_password='This world keeps accounts'", "TEST changed: wrong old 'That is not your password as it stan'; right old 'Your password is changed'; then the old one 'Wrong password' and the new one in=true; put back 'Your password is changed'", 'TEST silent: \[true, false\]', "TEST guessing: after_eight='Too many wrong passwords'"); Again = @("TEST accounts again: back=true wood=7 thief='Wrong password'") }
    @{ Name = "admin"; Pair = $true; Accounts = $true; Expect = @('Banned Bea of the Hill: breaking in'); Client = @("TEST silence: 'Bea of the Hill can no longer talk, send'; told 'Whoever runs this world has stopped you talking'; heard \[\]; list '1 silenced: Bea of the Hill'; 'Bea of the Hill may talk again\.'; then heard \[2, `"Bea of the Hill`", `"Free again`"\]", "TEST tell: she heard \[5, `"Ann`", `"a word`"\] and Ann saw \[5, `"to Bea of the Hill`", `"a word`"\]", "TEST kick: told='The server stops soon' answer='Bea of the Hill was put out' reason='You were put out of this world: for a test' back=true", "TEST ban: put_out='You are banned from this world: breaking in' barred='You are banned from this world: breaking in' other_name='You are banned' list='1 banned: Bea of the Hill \(breaking in\)' forgiven=true", "TEST password: short='A password needs' given='Bea of the Hill has a new password' old='Wrong password' new=true", 'TEST log: lines=\d\d joined=true kicked=true banned=true unbanned=true said=true wrong_password=true new_password=true') }
    @{ Name = "worlds"; Pair = $true; Worlds = $true; Expect = @('This world is on the list at http://127.0.0.1:24567'); Client = @('TEST worlds: listed=\["Test World \(0 of 8\) at 127.0.0.1 accounts=true hours=\[18.5, 21(\.0)?\]"\] rows=[1-9]', 'TEST list manners: unknown=404 junk=400 long=413 twice=429') }
    @{ Name = "crowd"; Pair = $true; Crowd = 25; Expect = @('STATS players=25 frames=(5[5-9]|60) a second'); Client = @('CROWD: joined=25 of 25  each hears of [1-9]') }
    @{ Name = "seen"; Pair = $true; Expect = @("TEST seen: .*now='Torch' lit=true swings=3", "after losing it: now='' lit=false"); Client = @("TEST seen: .*now='Iron Sword' lit=false swings=3", "after losing it: now='' lit=false") }
)
if ($Only.Count -gt 0) {
    $wanted = @($Only | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() })
    $unknown = @($wanted | Where-Object { $_ -notin ($tests | ForEach-Object { $_.Name }) })
    if ($unknown.Count -gt 0) { Write-Host ("No such test: " + ($unknown -join ", ")); exit 1 }
    $tests = @($tests | Where-Object { $_.Name -in $wanted })
}

function Start-Game([string]$tag, [string[]]$gameArgs, [switch]$Headless) {
    $all = @("--path", "`"$root`"", "--audio-driver", "Dummy")
    if ($Headless) { $all += "--headless" }
    $all += @("--") + $gameArgs
    return Start-Process $godot -ArgumentList $all -RedirectStandardOutput "$work\$tag.out" -RedirectStandardError "$work\$tag.err" -PassThru -WindowStyle Hidden
}

function Start-Test($test) {
    $name = $test.Name
    $run = @{ Test = $test; Began = Get-Date; Games = @(); Helpers = @(); Limit = 150 }
    if ($test.Crowd) {
        # The server never ends by itself; it is stopped when the crowd has gone.
        $run.Helpers += Start-Game "$name-host" @("--server", "--new-world", "--mute", "--stats", "--crowd-start", "--max-players=200", "--save=`"$work\$name.sav`"") -Headless
        Start-Sleep -Seconds 6
        $run.Games += Start-Game "$name-client" @("--join=127.0.0.1", "--mute", "--crowd=$($test.Crowd)", "--crowd-seconds=22", "--password=stand-in-pass") -Headless
    } elseif ($test.Worlds) {
        # The keeper of the list, a server that tells it, and a game at the menu that asks it.
        $run.Helpers += Start-Game "$name-list" @("--list-server", "--mute") -Headless
        Start-Sleep -Seconds 3
        $run.Helpers += Start-Game "$name-host" @("--server", "--new-world", "--mute", "--list=http://127.0.0.1:24567", "--world-name=`"Test World`"", "--war-hours=18.5-21", "--save=`"$work\$name.sav`"") -Headless
        Start-Sleep -Seconds 6
        $run.Games += Start-Game "$name-client" @("--mute", "--list=http://127.0.0.1:24567", "--test-$name") -Headless
    } elseif ($test.Accounts) {
        $run.Helpers += Start-Game "$name-host" @("--server", "--new-world", "--mute", "--allow-test-requests", "--join-seconds=5", "--save=`"$work\$name.sav`"") -Headless
        Start-Sleep -Seconds 6
        $run.Games += Start-Game "$name-client" @("--mute", "--test-$name", "--save=`"$work\$name.sav`"") -Headless
    } elseif ($test.Menu) {
        $run.Games += Start-Game $name @("--mute", "--test-$name")
        $run.Limit = 40
    } elseif ($test.Pair) {
        $run.Games += Start-Game "$name-host" @("--host", "--new-world", "--mute", "--save=`"$work\$name.sav`"", "--test-$name", "--screenshot=`"$work\$name-host.png`"")
        Start-Sleep -Seconds 4
        $run.Games += Start-Game "$name-client" @("--join=127.0.0.1", "--profile=test-b", "--mute", "--test-$name", "--screenshot=`"$work\$name-client.png`"")
    } elseif ($test.Fixture) {
        Copy-Item (Join-Path $root $test.Fixture) "$work\$name.sav"
        $run.Games += Start-Game $name @("--solo", "--mute", "--save=`"$work\$name.sav`"", "--test-$name")
    } else {
        $run.Games += Start-Game $name @("--solo", "--new-world", "--mute", "--save=`"$work\$name.sav`"", "--test-$name", "--screenshot=`"$work\$name.png`"")
    }
    return $run
}

# The second run of an "Again" test, on the world its first run left.
function Start-Again($run) {
    $name = $run.Test.Name
    $run.Second = $true
    if ($run.Test.Accounts) {
        foreach ($helper in $run.Helpers) { try { $helper.Kill() } catch {} }
        Start-Sleep -Seconds 2
        $run.Helpers = @(Start-Game "$name-host2" @("--server", "--mute", "--allow-test-requests", "--save=`"$work\$name.sav`"") -Headless)
        Start-Sleep -Seconds 6
        $run.Games = @(Start-Game "$name-again" @("--mute", "--test-accounts-again") -Headless)
    } else {
        $run.Games = @(Start-Game "$name-again" @("--solo", "--mute", "--save=`"$work\$name.sav`"", "--test-$name-again"))
    }
}

# Why a finished test failed, or nothing if it passed.
function Get-Problems($run, [bool]$timedOut) {
    $test = $run.Test
    $problems = @()
    if ($timedOut) { $problems += "did not finish in $($run.Limit) seconds" }
    $tags = @($test.Name)
    $wants = @(, $test.Expect)
    if ($test.Pair) {
        $tags = @("$($test.Name)-host", "$($test.Name)-client")
        $wants = @($test.Expect, $test.Client)
    }
    if ($test.Again) {
        $tags += "$($test.Name)-again"
        $wants += , $test.Again
    }
    for ($i = 0; $i -lt $tags.Count; $i++) {
        $side = ""
        if ($test.Pair) { $side = @("host: ", "client: ", "")[$i] }
        if ($tags[$i] -like "*-again") { $side = "second run: " }
        $lines = @(Get-Content "$work\$($tags[$i]).out" -ErrorAction SilentlyContinue)
        foreach ($pattern in $wants[$i]) {
            if (-not ($lines -match $pattern)) { $problems += "${side}no line matching  $pattern" }
        }
        $errors = @(Get-Content "$work\$($tags[$i]).err" -ErrorAction SilentlyContinue | Where-Object { $_ -match "SCRIPT ERROR|Parse Error|Parser Error" })
        if ($errors.Count -gt 0) { $problems += "${side}$($errors[0].Trim())" }
    }
    return $problems
}

$failed = 0
$passed = 0
$began = Get-Date
$queue = New-Object System.Collections.Queue
foreach ($t in $tests) { $queue.Enqueue($t) }
$running = @()
Write-Host "Running $($tests.Count) tests, up to $Jobs at once. This takes a few minutes."
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
    # Tests with two players share one network port, so they run alone.
    $pairRunning = @($running | Where-Object { $_.Test.Pair }).Count -gt 0
    while ($queue.Count -gt 0 -and $running.Count -lt $Jobs -and -not $pairRunning) {
        if ($queue.Peek().Pair -and $running.Count -gt 0) { break }
        $next = Start-Test $queue.Dequeue()
        $running += $next
        if ($next.Test.Pair) { $pairRunning = $true }
    }
    Start-Sleep -Milliseconds 500
    $still = @()
    foreach ($run in $running) {
        $alive = @($run.Games | Where-Object { -not $_.HasExited })
        $late = ((Get-Date) - $run.Began).TotalSeconds -gt $run.Limit
        if ($alive.Count -gt 0 -and -not $late) { $still += $run; continue }
        if (-not $late -and $run.Test.Again -and -not $run.Second) {
            Start-Again $run
            $still += $run
            continue
        }
        foreach ($game in @($alive) + @($run.Helpers)) { try { $game.Kill() } catch {} }
        Start-Sleep -Milliseconds 300
        $problems = @(Get-Problems $run $late)
        $took = [int]((Get-Date) - $run.Began).TotalSeconds
        if ($problems.Count -eq 0) {
            $passed++
            Write-Host ("PASS  {0,-9} {1,3} s" -f $run.Test.Name, $took) -ForegroundColor Green
        } else {
            $failed++
            Write-Host ("FAIL  {0,-9} {1,3} s" -f $run.Test.Name, $took) -ForegroundColor Red
            foreach ($p in $problems) { Write-Host "        $p" }
        }
    }
    $running = $still
}

$total = [int]((Get-Date) - $began).TotalSeconds
Write-Host ""
if ($failed -eq 0) {
    Write-Host "All $passed tests passed in $total seconds." -ForegroundColor Green
} else {
    Write-Host "$failed of $($passed + $failed) tests failed in $total seconds. Each game's output is in $work" -ForegroundColor Red
}
if (-not $Keep -and $failed -eq 0) { Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue }
exit $failed
