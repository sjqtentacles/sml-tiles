signature TILES =
sig
  (* Raised on a NaN coordinate, a zoom outside [0, maxZoom], or a tile column
     or row outside [0, 2^z). *)
  exception Tile of string

  (* The deepest supported zoom, 30: tile indices then fit a 32-bit `int`. *)
  val maxZoom : int

  (* `lonToTileX lon z` / `latToTileY lat z`: the tile column / row holding the
     coordinate. Out-of-range coordinates are clamped to the nearest valid tile
     (longitude 180 is in the last column; latitudes beyond the Web Mercator
     limit of about +/-85.0511 are in the first or last row). *)
  val lonToTileX : real -> int -> int
  val latToTileY : real -> int -> int

  (* `tileToLon z x y` is (west, east) and `tileToLat z x y` is (south, north),
     in degrees. The index 2^z, one past the last tile, is allowed too, so that
     `#1 (tileToLon z (x + 1) y)` and `#2 (tileToLat z x (y + 1))` give the far
     edges of every tile. *)
  val tileToLon : int -> int -> int -> real * real
  val tileToLat : int -> int -> int -> real * real
  val tileCenter : int -> int -> int -> Proj.point

  (* A slippy-map tile coordinate. *)
  type tile = { z : int, x : int, y : int }

  (* Is this a real tile: 0 <= z <= maxZoom and 0 <= x, y < 2^z? The functions
     below that take a tile raise `Tile` when it is not. *)
  val isValid : tile -> bool

  (* Geographic bounding box of a tile, in degrees. *)
  type bounds = { north : real, south : real, east : real, west : real }

  (* `tileBounds z x y` is the lat/lon extent covered by tile (z,x,y). *)
  val tileBounds : int -> int -> int -> bounds

  (* Bing Maps quadkey encode/decode. `quadkey z x y` is the base-4 quadkey
     string of length z; `quadkeyToTile` is its inverse (raises `Quadkey` on a
     malformed string or one longer than maxZoom). *)
  exception Quadkey of string
  val quadkey : int -> int -> int -> string
  val quadkeyToTile : string -> tile

  (* `parent t` is the tile one zoom level up that contains `t` (raises
     `Quadkey` at zoom 0). `children t` are the four tiles one level down
     (raises `Tile` at maxZoom). *)
  val parent : tile -> tile
  val children : tile -> tile list

  (* The up-to-eight orthogonal/diagonal neighbours of `t` at the same zoom,
     dropping any that fall outside the valid [0, 2^z) range (no wraparound). *)
  val neighbors : tile -> tile list
end
