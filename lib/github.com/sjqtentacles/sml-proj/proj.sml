structure Proj :> PROJ =
struct
  type point = { lat : real, lon : real }
  val r = 6378137.0

  fun toRad d = d * Math.pi / 180.0
  fun toDeg r = r * 180.0 / Math.pi

  (* The latitude at which y reaches pi * R, the edge of the square map. *)
  val maxLatitude = toDeg (Math.atan (Math.sinh Math.pi))

  (* y is computed for |lat| and the sign restored, so it is exactly odd in the
     latitude and exactly zero on the equator. A NaN latitude fails the clip
     test and propagates. *)
  fun webMercatorForward { lat, lon } =
    let val x = r * toRad lon
        val edge = Math.pi * r
        val a = Real.abs lat
        val y =
          if a >= maxLatitude then edge
          else
            let val phi = toRad a
                val y = r * Math.ln (Math.tan phi + 1.0 / Math.cos phi)
            in if y > edge then edge else y end
    in (x, if lat < 0.0 then ~y else y) end

  fun webMercatorInverse (x, y) =
    let val lon = toDeg (x / r)
        val lat = toDeg (2.0 * Math.atan (Math.exp (y / r)) - Math.pi / 2.0)
    in { lat = lat, lon = lon } end

  fun equirectForward { lat, lon } =
    let val x = r * toRad lon
        val y = r * toRad lat
    in (x, y) end

  fun equirectInverse (x, y) =
    let val lon = toDeg (x / r)
        val lat = toDeg (y / r)
    in { lat = lat, lon = lon } end

  datatype projection = WebMercator | Equirectangular

  fun forward WebMercator p = webMercatorForward p
    | forward Equirectangular p = equirectForward p

  fun inverse WebMercator xy = webMercatorInverse xy
    | inverse Equirectangular xy = equirectInverse xy

  val radius = r
end
