structure Tests = struct
  open Harness
  structure T = Tiles
  fun tstr ({z,x,y} : T.tile) = "(" ^ Int.toString z ^ "," ^ Int.toString x ^ "," ^ Int.toString y ^ ")"
  fun checkTile name (e, a) = checkString name (tstr e, tstr a)
  fun member t xs = List.exists (fn u => u = t) xs
  fun run () = let
    val () = section "slippy tile z0"
    val () = checkInt "origin x" (0, T.lonToTileX 0.0 0)
    val () = checkInt "origin y" (0, T.latToTileY 0.0 0)
    val () = section "zoom 12 reference"
    val () = checkInt "SF-ish x" (655, T.lonToTileX (~122.4194) 12)
    val c = T.tileCenter 0 0 0
    val () = checkRealTol 1E~3 "center lat" (0.0, #lat c)

    val () = section "tileBounds"
    val b = T.tileBounds 0 0 0
    val () = checkRealTol 1E~3 "z0 west" (~180.0, #west b)
    val () = checkRealTol 1E~3 "z0 east" (180.0, #east b)
    val () = checkRealTol 1E~3 "z0 north" (85.0511, #north b)
    val () = checkRealTol 1E~3 "z0 south" (~85.0511, #south b)
    (* consistency with tileToLon/tileToLat *)
    val b2 = T.tileBounds 4 5 6
    val (lon0, lon1) = T.tileToLon 4 5 6
    val (lat0, lat1) = T.tileToLat 4 5 6
    val () = checkRealTol 1E~6 "west matches tileToLon" (lon0, #west b2)
    val () = checkRealTol 1E~6 "east matches tileToLon" (lon1, #east b2)
    val () = check "north >= south" (#north b2 >= #south b2)

    val () = section "quadkey encode"
    val () = checkString "z0 -> empty" ("", T.quadkey 0 0 0)
    val () = checkString "z1 0,0 -> 0" ("0", T.quadkey 1 0 0)
    val () = checkString "z1 1,0 -> 1" ("1", T.quadkey 1 1 0)
    val () = checkString "z1 0,1 -> 2" ("2", T.quadkey 1 0 1)
    val () = checkString "z1 1,1 -> 3" ("3", T.quadkey 1 1 1)
    val () = checkString "z3 3,5 -> 213" ("213", T.quadkey 3 3 5)

    val () = section "quadkey decode (round-trip)"
    val () = checkTile "decode 213" ({z=3,x=3,y=5}, T.quadkeyToTile "213")
    val () = checkTile "decode 0" ({z=1,x=0,y=0}, T.quadkeyToTile "0")
    val () = checkTile "decode empty -> z0" ({z=0,x=0,y=0}, T.quadkeyToTile "")
    val () = checkRaises "decode bad char raises" (fn () => T.quadkeyToTile "21x")

    val () = section "parent / children"
    val () = checkTile "parent of (3,3,5)" ({z=2,x=1,y=2}, T.parent {z=3,x=3,y=5})
    val () = checkRaises "parent at z0 raises" (fn () => T.parent {z=0,x=0,y=0})
    val kids = T.children {z=2,x=1,y=2}
    val () = checkInt "four children" (4, List.length kids)
    val () = check "child (3,2,4)" (member {z=3,x=2,y=4} kids)
    val () = check "child (3,3,4)" (member {z=3,x=3,y=4} kids)
    val () = check "child (3,2,5)" (member {z=3,x=2,y=5} kids)
    val () = check "child (3,3,5)" (member {z=3,x=3,y=5} kids)

    val () = section "neighbors"
    (* corner tile (1,0,0): only 3 valid neighbors (no wrap) *)
    val ns = T.neighbors {z=1,x=0,y=0}
    val () = checkInt "corner has 3 neighbors" (3, List.length ns)
    val () = check "neighbor (1,1,0)" (member {z=1,x=1,y=0} ns)
    val () = check "neighbor (1,0,1)" (member {z=1,x=0,y=1} ns)
    val () = check "neighbor (1,1,1)" (member {z=1,x=1,y=1} ns)
    val () = check "does not include self" (not (member {z=1,x=0,y=0} ns))
    (* interior tile at z=4 has all 8 neighbors *)
    val ns2 = T.neighbors {z=4,x=8,y=8}
    val () = checkInt "interior has 8 neighbors" (8, List.length ns2)

    val () = section "out-of-range coordinates clamp"
    val () = checkInt "lon 180 is the last column" (7, T.lonToTileX 180.0 3)
    val () = checkInt "lon -180 is column 0" (0, T.lonToTileX ~180.0 3)
    val () = checkInt "lon 540" (7, T.lonToTileX 540.0 3)
    val () = checkInt "lon -200" (0, T.lonToTileX ~200.0 3)
    val () = checkInt "lon 180 at zoom 0" (0, T.lonToTileX 180.0 0)
    val () = checkInt "lon 180 at zoom 30" (1073741823, T.lonToTileX 180.0 30)
    val () = checkInt "lat 86" (0, T.latToTileY 86.0 10)
    val () = checkInt "lat -86" (1023, T.latToTileY ~86.0 10)
    val () = checkInt "lat 90" (0, T.latToTileY 90.0 10)
    val () = checkInt "lat -90" (1023, T.latToTileY ~90.0 10)
    val () = checkInt "lat -90 at zoom 0" (0, T.latToTileY ~90.0 0)
    val () = checkInt "lat 91" (0, T.latToTileY 91.0 10)
    val () = checkInt "lat -90 at zoom 30" (1073741823, T.latToTileY ~90.0 30)

    fun outcome f = (ignore (f ()); "ok")
      handle T.Tile _ => "Tile" | T.Quadkey _ => "Quadkey" | _ => "other"
    fun raisesTile name f = checkString name ("Tile", outcome f)
    val nan = 0.0 / 0.0
    val () = raisesTile "NaN longitude" (fn () => T.lonToTileX nan 3)
    val () = raisesTile "NaN latitude" (fn () => T.latToTileY nan 3)

    val () = section "tile edges map back to their own tile"
    val () = checkInt "north edge of (2,0,1)" (1, T.latToTileY (#2 (T.tileToLat 2 0 1)) 2)
    fun rowOk z y = T.latToTileY (#2 (T.tileToLat z 0 y)) z = y
    fun colOk z x = T.lonToTileX (#1 (T.tileToLon z x 0)) z = x
    fun size z = if z = 0 then 1 else 2 * size (z - 1)
    val () = check "every row and column, zooms 0 to 10"
      (List.all (fn z => List.all (fn i => rowOk z i andalso colOk z i)
                                  (List.tabulate (size z, fn i => i)))
                (List.tabulate (11, fn z => z)))
    val () = check "sampled rows and columns, zooms 11 to 30"
      (List.all (fn z => let val step = size (z - 10)
                         in List.all (fn i => rowOk z (i * step + i mod step)
                                                  andalso colOk z (i * step + i mod step))
                                     (List.tabulate (1024, fn i => i)) end)
                (List.tabulate (20, fn i => i + 11)))

    val () = section "tiles that do not exist"
    val () = raisesTile "quadkey column past the edge" (fn () => T.quadkey 2 9 9)
    val () = raisesTile "quadkey column 2^z" (fn () => T.quadkey 2 4 0)
    val () = raisesTile "quadkey row 2^z" (fn () => T.quadkey 2 0 4)
    val () = checkString "quadkey last tile" ("33", T.quadkey 2 3 3)
    val () = raisesTile "quadkey negative column" (fn () => T.quadkey 2 ~1 0)
    val () = raisesTile "quadkey negative zoom" (fn () => T.quadkey ~1 0 0)
    val () = raisesTile "neighbors negative zoom" (fn () => T.neighbors {z = ~1, x = 0, y = 0})
    val () = raisesTile "neighbors zoom 31" (fn () => T.neighbors {z = 31, x = 0, y = 0})
    val () = checkInt "neighbors zoom 30" (3, List.length (T.neighbors {z = 30, x = 0, y = 0}))
    val () = raisesTile "tileToLon" (fn () => T.tileToLon 2 5 0)
    val () = raisesTile "tileToLat" (fn () => T.tileToLat 2 0 5)
    val () = raisesTile "tileToLon negative" (fn () => T.tileToLon 2 ~1 0)
    val () = raisesTile "tileToLat negative" (fn () => T.tileToLat 2 0 ~1)
    val () = check "column 2^z starts at the east edge of the map"
      (Real.abs (#1 (T.tileToLon 2 4 0) - 180.0) <= 1e~9)
    val () = check "row 2^z starts at the south edge of the map"
      (Real.abs (#2 (T.tileToLat 2 0 4) + 85.0511287798066) <= 1e~9)
    val () = raisesTile "tileBounds column 2^z" (fn () => T.tileBounds 2 4 0)
    val () = raisesTile "tileCenter row 2^z" (fn () => T.tileCenter 2 0 4)
    val () = raisesTile "tileBounds" (fn () => T.tileBounds 2 0 ~1)
    val () = raisesTile "tileCenter" (fn () => T.tileCenter 2 4 0)
    val () = raisesTile "lonToTileX zoom 31" (fn () => T.lonToTileX 0.0 31)
    val () = raisesTile "latToTileY zoom -1" (fn () => T.latToTileY 0.0 ~1)
    val () = raisesTile "parent" (fn () => T.parent {z = 2, x = 4, y = 0})
    val () = checkString "parent at zoom 0 is still Quadkey"
      ("Quadkey", outcome (fn () => T.parent {z = 0, x = 0, y = 0}))
    val () = raisesTile "children" (fn () => T.children {z = 2, x = 0, y = 4})
    val () = raisesTile "children at maxZoom" (fn () => T.children {z = 30, x = 0, y = 0})
    val () = checkBool "isValid" (true, T.isValid {z = 2, x = 3, y = 3})
    val () = checkBool "isValid rejects"
      (false, List.exists T.isValid [{z = 2, x = 4, y = 0}, {z = 2, x = 0, y = 4},
                                     {z = 2, x = ~1, y = 0}, {z = ~1, x = 0, y = 0},
                                     {z = 31, x = 0, y = 0}])

    val () = section "quadkey length limit"
    fun zeros n = String.implode (List.tabulate (n, fn _ => #"0"))
    val () = checkTile "30 digits" ({z = 30, x = 0, y = 0}, T.quadkeyToTile (zeros 30))
    val () = checkTile "30 threes" ({z = 30, x = 1073741823, y = 1073741823},
      T.quadkeyToTile (String.map (fn _ => #"3") (zeros 30)))
    val () = checkString "31 digits" ("Quadkey", outcome (fn () => T.quadkeyToTile (zeros 31)))
    val () = checkString "32 digits" ("Quadkey", outcome (fn () => T.quadkeyToTile (zeros 32)))
  in Harness.run () end
end

