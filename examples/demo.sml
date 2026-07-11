(* demo.sml - convert a fixed lon/lat (San Francisco) to slippy-map tile
   coordinates, inspect its bounds/center/quadkey, and walk parent/children/
   neighbors. Reals are printed with a forced-decimal formatter (Real.fmt
   FIX, negative zero normalized) rather than Real.toString, so output is
   byte-identical under MLton and Poly/ML. *)

structure Ti = Tiles

fun fmt d x =
  let val x' = if Real.== (x, 0.0) then 0.0 else x  (* normalize ~0.0 to 0.0 *)
  in Real.fmt (StringCvt.FIX (SOME d)) x' end

val () = print "=== sml-tiles demo ===\n\n"

val lon = ~122.4194
val lat = 37.7749
val z = 10

val () = print "-- lon/lat to tile coordinates (San Francisco, zoom 10) --\n"
val tx = Ti.lonToTileX lon z
val ty = Ti.latToTileY lat z
val () = print ("  lon=" ^ fmt 4 lon ^ " lat=" ^ fmt 4 lat ^ " z=" ^ Int.toString z
                ^ "  -> tile (" ^ Int.toString tx ^ "," ^ Int.toString ty ^ ")\n")

val () = print "\n-- tile bounds and center --\n"
val b = Ti.tileBounds z tx ty
val () = print ("  bounds N=" ^ fmt 4 (#north b) ^ " S=" ^ fmt 4 (#south b)
                ^ " E=" ^ fmt 4 (#east b) ^ " W=" ^ fmt 4 (#west b) ^ "\n")
val c = Ti.tileCenter z tx ty
val () = print ("  center lat=" ^ fmt 4 (#lat c) ^ " lon=" ^ fmt 4 (#lon c) ^ "\n")

val () = print "\n-- quadkey encode/decode round-trip --\n"
val qk = Ti.quadkey z tx ty
val () = print ("  quadkey = " ^ qk ^ "\n")
val decoded = Ti.quadkeyToTile qk
val () = print ("  decoded = (z=" ^ Int.toString (#z decoded)
                ^ ",x=" ^ Int.toString (#x decoded)
                ^ ",y=" ^ Int.toString (#y decoded) ^ ")\n")

val () = print "\n-- parent / children / neighbors --\n"
val tile = {z = z, x = tx, y = ty}
val p = Ti.parent tile
val () = print ("  parent   = (z=" ^ Int.toString (#z p)
                ^ ",x=" ^ Int.toString (#x p) ^ ",y=" ^ Int.toString (#y p) ^ ")\n")
val kids = Ti.children tile
val () = print ("  children = ["
                ^ String.concatWith ","
                    (List.map (fn t => "(" ^ Int.toString (#x t) ^ "," ^ Int.toString (#y t) ^ ")") kids)
                ^ "]\n")
val nbrs = Ti.neighbors tile
val () = print ("  neighbors = ["
                ^ String.concatWith ","
                    (List.map (fn t => "(" ^ Int.toString (#x t) ^ "," ^ Int.toString (#y t) ^ ")") nbrs)
                ^ "]\n")
