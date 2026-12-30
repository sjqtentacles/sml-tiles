(* proj.sig — cartographic projections (Web Mercator + equirectangular). *)

signature PROJ =
sig
  type point = { lat : real, lon : real }

  (* ---- Web Mercator (EPSG:3857) ----
     Forward clips latitudes beyond +/-maxLatitude (about 85.0511 degrees) to
     y = +/-(pi * radius), the edge of the square map. NaN propagates. *)
  val maxLatitude : real
  val webMercatorForward : point -> real * real
  val webMercatorInverse : real * real -> point

  (* ---- Equirectangular / Plate Carree (EPSG:4087 with standard parallel 0) ----
     Forward maps lon/lat (degrees) to metres: x = R*lon, y = R*lat. *)
  val equirectForward : point -> real * real
  val equirectInverse : real * real -> point

  (* A named projection bundling a forward/inverse pair, so callers can select a
     projection at runtime. *)
  datatype projection = WebMercator | Equirectangular

  val forward : projection -> point -> real * real
  val inverse : projection -> real * real -> point

  (* The WGS84 semi-major axis (metres) used by these spherical projections. *)
  val radius : real
end
