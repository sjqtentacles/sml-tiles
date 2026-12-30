# sml-tiles

[![CI](https://github.com/sjqtentacles/sml-tiles/actions/workflows/ci.yml/badge.svg)](https://github.com/sjqtentacles/sml-tiles/actions/workflows/ci.yml)

Slippy-map (Web Mercator) tile math for Standard ML: convert between
longitude/latitude and XYZ tile coordinates (the same scheme used by
OpenStreetMap and most web map tiles), compute a tile's geographic bounds,
encode/decode quadkeys, and walk the tile hierarchy via parent/children/neighbor
helpers.

## API

```sml
Tiles.lonToTileX lon z      (* tile column at zoom z *)
Tiles.latToTileY lat z      (* tile row at zoom z *)
Tiles.tileToLon z x y       (* (westLon, eastLon) edges of a tile *)
Tiles.tileToLat z x y       (* (southLat, northLat) edges of a tile *)
Tiles.tileCenter z x y      (* { lat, lon } center, as a Proj.point *)

exception Tile of string    (* NaN coordinate, or zoom/column/row out of range *)
Tiles.maxZoom               (* 30, the deepest supported zoom *)

type tile   = { z : int, x : int, y : int }
type bounds = { north : real, south : real, east : real, west : real }

Tiles.isValid t             (* 0 <= z <= maxZoom and 0 <= x, y < 2^z *)
Tiles.tileBounds z x y      (* geographic bounding box of a tile *)

(* Bing Maps quadkeys *)
Tiles.quadkey z x y         (* encode -> base-4 string of length z *)
Tiles.quadkeyToTile s       (* decode -> tile (raises Quadkey on bad input) *)

(* tile pyramid navigation *)
Tiles.parent t              (* tile one zoom up (raises Quadkey at z=0) *)
Tiles.children t            (* the four tiles one zoom down *)
Tiles.neighbors t           (* up to 8 same-zoom neighbours, no wraparound *)
```

```sml
Tiles.lonToTileX 0.0 1               (* 1 *)
Tiles.tileBounds 0 0 0               (* { north≈85.05, south≈-85.05, east=180, west=-180 } *)
Tiles.quadkey 3 3 5                  (* "213" *)
Tiles.quadkeyToTile "213"            (* { z=3, x=3, y=5 } *)
Tiles.parent { z=3, x=3, y=5 }       (* { z=2, x=1, y=2 } *)
Tiles.children { z=2, x=1, y=2 }     (* four z=3 tiles *)
Tiles.neighbors { z=1, x=0, y=0 }    (* 3 tiles (corner, no wrap) *)
```

## Scope and limitations

- Implements the **Web Mercator / EPSG:3857** projection used by XYZ tiles;
  latitudes are valid within the Mercator limit (≈ ±85.05°). `lonToTileX` and
  `latToTileY` clamp out-of-range coordinates to the nearest valid tile.
- Zoom levels run from 0 to `maxZoom` (30). Functions given a tile that does
  not exist raise `Tile` (`tileToLon` and `tileToLat` also take the index `2^z`,
  whose first edge is the far edge of the map); quadkeys longer than 30 digits raise `Quadkey`.
- Pure coordinate math — no tile fetching, caching, or image handling.
- `neighbors` does not wrap around the antimeridian or poles; out-of-range
  candidates are dropped.
- `tileCenter`/`tileBounds` depend on `sml-proj` for the `Proj.point` type.

## Installing with smlpkg

```sh
smlpkg add github.com/sjqtentacles/sml-tiles
smlpkg sync
```

Reference from your `.mlb`:

```
lib/github.com/sjqtentacles/sml-tiles/tiles.mlb
```

## Building and testing

```sh
make test        # MLton
make test-poly   # Poly/ML
make all-tests   # both
make clean
```

## Example

`make example` builds and runs [`examples/demo.sml`](examples/demo.sml), which
converts a fixed lon/lat to slippy-map tile coordinates, inspects its
bounds/center/quadkey, and walks parent/children/neighbors (output is
byte-identical under MLton and Poly/ML):

```
=== sml-tiles demo ===

-- lon/lat to tile coordinates (San Francisco, zoom 10) --
  lon=~122.4194 lat=37.7749 z=10  -> tile (163,395)

-- tile bounds and center --
  bounds N=37.9962 S=37.7186 E=~122.3438 W=~122.6953
  center lat=37.8574 lon=~122.5195

-- quadkey encode/decode round-trip --
  quadkey = 0230102033
  decoded = (z=10,x=163,y=395)

-- parent / children / neighbors --
  parent   = (z=9,x=81,y=197)
  children = [(326,790),(327,790),(326,791),(327,791)]
  neighbors = [(162,394),(163,394),(164,394),(162,395),(164,395),(162,396),(163,396),(164,396)]
```

## Project layout

```
sml.pkg
Makefile
lib/github.com/sjqtentacles/sml-tiles/
  tiles.sig
  tiles.sml    lon/lat <-> XYZ, bounds, quadkeys, parent/children/neighbors
  tiles.mlb
test/
  test.sml     tile coords, tileBounds, quadkey round-trip, pyramid nav
```

## License

MIT. See [LICENSE](LICENSE).
