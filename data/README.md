# Data files

| File | Contents |
|---|---|
| `Test1_interface_in_XZ_coords.mat` | Struct array `coord`: digitised ice-front profiles for Test 1 (H_eff = 0.08 m, T = 1.54 s) at t = 0, 10, 20, 30 min. Fields: `filename`, `points_xy_px`, `x0_px`, `y0_px`, `cm_per_px_x`, `cm_per_px_y`, `points_XZ_cm` (N x 2, [X_cm Z_cm], x = 0 at initial ice front, z = 0 at MSL, z positive up). |
| `Test2_interface_in_XZ_coords.mat` | Same structure for Test 2 (H_eff = 0.117 m, T = 0.87 s) at t = 2, 12, 22, 32 min of video time (0, 10, 20, 30 min of wave action). |
| `Test1_temperature.mat` | Variables `time` (timestamp strings, dd/MM/yyyy HH:mm:ss:SSS) and `temperatures` (N x 4, degC) from the four iButton sensors, Test 1. |
| `Test2_temperature.mat` | Same for Test 2. |

Water depth d = 0.31 m and test duration 1800 s for both tests.
Thermal driving: DeltaT = 9.73 degC (Test 1), 16.86 degC (Test 2), defined
as the T2 reading at the instant T3 first crosses 0 degC.
