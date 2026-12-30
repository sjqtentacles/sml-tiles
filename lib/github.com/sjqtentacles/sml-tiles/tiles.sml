structure Tiles :> TILES =
struct
  val pi = Math.pi
  fun pow2 z = Math.pow (2.0, Real.fromInt z)

  exception Tile of string
  val maxZoom = 30

  (* 2^i for small non-negative i *)
  fun pow2int 0 = 1
    | pow2int i = 2 * pow2int (i - 1)

  fun checkZoom z =
    if z >= 0 andalso z <= maxZoom then ()
    else raise Tile ("zoom out of range: " ^ Int.toString z)
  fun inRange z i = i >= 0 andalso i < pow2int z
  fun checkIndex what z i =
    (checkZoom z;
     if inRange z i then ()
     else raise Tile (what ^ " out of range at zoom " ^ Int.toString z ^ ": "
                      ^ Int.toString i))

  (* For the edge functions one past the last index is also meaningful: its
     first edge is the far edge of the map, as in `tileToLon z (x + 1) y`. *)
  fun checkEdge what z i =
    if z >= 0 andalso z <= maxZoom andalso i = pow2int z then ()
    else checkIndex what z i

  (* The index, clamped to [0, 2^z), of the tile holding `frac`, a position
     across the whole map with 0.0 at the first tile's outer edge and 1.0 at
     the last's. *)
  fun fracToIndex frac z =
    let val () = checkZoom z
        val f = frac * pow2 z
        val last = pow2int z - 1
    in if Real.isNan f then raise Tile "coordinate is not a number"
       else if f <= 0.0 then 0
       else if f >= Real.fromInt last then last
       else Real.floor f end

  fun lonToTileX lon z = fracToIndex ((lon + 180.0) / 360.0) z

  val maxLat = 85.0511287798066
  fun latToTileY lat z =
    let val lat' = if lat > maxLat then maxLat
                   else if lat < ~maxLat then ~maxLat else lat
        val t = Math.tan (lat' * pi / 180.0)
        (* asinh |t|, then the sign: ln (t + sqrt ...) cancels for t < 0 *)
        val a = Math.ln (Real.abs t + Math.sqrt (t * t + 1.0))
        val n = (if t < 0.0 then ~a else a) / pi
        (* The epsilon keeps a tile's own north edge, as computed by tileToLat,
           from rounding into the row above. *)
    in fracToIndex ((1.0 - n) / 2.0 + 1E~14) z end
  fun tileToLon z x _ =
    let val () = checkEdge "column" z x
        val n = pow2 z
        val lon0 = Real.fromInt x / n * 360.0 - 180.0
        val lon1 = Real.fromInt (x + 1) / n * 360.0 - 180.0
    in (lon0, lon1) end
  fun tileToLat z _ y =
    let val () = checkEdge "row" z y
        fun latOf ny =
          let val n = pi - 2.0 * pi * ny / pow2 z
          in 180.0 / pi * Math.atan (Math.sinh n) end
    in (latOf (Real.fromInt (y + 1)), latOf (Real.fromInt y)) end
  fun tileCenter z x y =
    let val () = (checkIndex "column" z x; checkIndex "row" z y)
        val (lon0, lon1) = tileToLon z x y
        val (lat0, lat1) = tileToLat z x y
    in { lat = (lat0 + lat1) / 2.0, lon = (lon0 + lon1) / 2.0 } end

  type tile = { z : int, x : int, y : int }
  type bounds = { north : real, south : real, east : real, west : real }

  fun isValid { z, x, y } =
    z >= 0 andalso z <= maxZoom andalso inRange z x andalso inRange z y
  fun checkTile { z, x, y } = (checkIndex "column" z x; checkIndex "row" z y)

  exception Quadkey of string

  fun tileBounds z x y =
    let val () = checkTile { z = z, x = x, y = y }
        val (lon0, lon1) = tileToLon z x y
        val (lat0, lat1) = tileToLat z x y
    in { west = lon0, east = lon1,
         south = Real.min (lat0, lat1), north = Real.max (lat0, lat1) } end

  fun quadkey z x y =
    let val () = checkTile { z = z, x = x, y = y }
        fun digit i =
          let val bit = pow2int (i - 1)
              val xb = (x div bit) mod 2
              val yb = (y div bit) mod 2
              val d = xb + 2 * yb
          in Char.chr (Char.ord #"0" + d) end
        fun loop i acc = if i = 0 then acc else loop (i - 1) (digit i :: acc)
    in String.implode (List.rev (loop z [])) end

  fun quadkeyToTile s =
    let val z = String.size s
        val () = if z > maxZoom then raise Quadkey "longer than the maximum zoom"
                 else ()
        fun step (c, (x, y, i)) =
          let val bit = pow2int (i - 1)
              val (dx, dy) =
                case c of
                    #"0" => (0, 0)
                  | #"1" => (1, 0)
                  | #"2" => (0, 1)
                  | #"3" => (1, 1)
                  | _ => raise Quadkey ("bad digit: " ^ str c)
          in (x + dx * bit, y + dy * bit, i - 1) end
        val (x, y, _) = List.foldl step (0, 0, z) (String.explode s)
    in { z = z, x = x, y = y } end

  fun parent { z, x, y } =
    if (checkTile { z = z, x = x, y = y }; z = 0) then raise Quadkey "no parent at zoom 0"
    else { z = z - 1, x = x div 2, y = y div 2 }

  fun children { z, x, y } =
    let val () = checkTile { z = z, x = x, y = y }
        val z' = z + 1
        val () = checkZoom z'
        val x0 = x * 2 and y0 = y * 2
    in [ { z = z', x = x0,     y = y0 },
         { z = z', x = x0 + 1, y = y0 },
         { z = z', x = x0,     y = y0 + 1 },
         { z = z', x = x0 + 1, y = y0 + 1 } ] end

  fun neighbors { z, x, y } =
    let val () = checkTile { z = z, x = x, y = y }
        val maxc = pow2int z
        val deltas = [(~1,~1),(0,~1),(1,~1),(~1,0),(1,0),(~1,1),(0,1),(1,1)]
        val cand = List.map (fn (dx, dy) => { z = z, x = x + dx, y = y + dy }) deltas
    in List.filter (fn { x, y, ... } => x >= 0 andalso y >= 0 andalso x < maxc andalso y < maxc) cand end
end
