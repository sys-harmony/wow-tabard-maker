-- Tabard Maker - Data: the game's tabard textures and colors. Made by tools/data.py, build 1.60.1.71619.
local ADDON, ns = ...

-- How many emblems, emblem colors, borders, border colors and backgrounds
ns.COUNTS = { 196, 17, 6, 17, 51 }

-- { first value, its file, files from one value to the next, how many values }
-- The file is the lower half in the first color; each color then takes two files, lower and upper half.
ns.EMBLEM_FILES = {
    { 0, 180398, 34, 10 },
    { 10, 181078, 374, 7 },
    { 17, 183356, 34, 83 },
    { 100, 180738, 34, 10 },
    { 110, 181112, 34, 10 },
    { 120, 181486, 34, 10 },
    { 130, 181860, 34, 10 },
    { 140, 182234, 34, 10 },
    { 150, 182608, 34, 10 },
    { 160, 182982, 34, 10 },
    { 170, 465224, 34, 18 },
    { 188, 467279, 34, 8 },
}
ns.BORDER_FILES = {
    { 0, 180162, 34, 6 },
}
ns.BACKGROUND_FILE = 180060

-- [part] = its colors, in the game's order
ns.COLORS = {
    [2] = {
        "670021", "672300", "674500", "675600", "636700", "516700", "376700", "00671f", "006757", "004867",
        "092a5d", "56095d", "5d094f", "54370a", "b1b8b1", "101517", "dfa55a",
    },
    [4] = {
        "670021", "672300", "674500", "675600", "639400", "63a300", "63b300", "00671f", "008e90", "006793",
        "00317c", "6d0077", "7b0067", "54370a", "ffffff", "0f1415", "f9cc30",
    },
    [5] = {
        "ff2088", "bd005b", "9e0036", "ff891b", "e14500", "b1002e", "ffb317", "f68700", "ae4b00", "fffc14",
        "f3ca00", "c49b00", "ffff14", "d8dd00", "a6ac00", "e3f618", "b7c003", "8e9700", "bcf61b", "88ba03",
        "588000", "1eff68", "04c347", "00820f", "1ef7c1", "04b78f", "009061", "21dcff", "009dc5", "006391",
        "4d8eda", "2c6aae", "003582", "d34ac8", "ad29ac", "860f9a", "ff38fa", "c900c3", "9b00a6", "ff1fbf",
        "d30087", "a30068", "c58132", "875513", "4f2300", "232323", "646464", "b4bba8", "d7ddcb", "ffffff",
        "fc6891",
    },
}
