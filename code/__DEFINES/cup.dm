// Движок Cup объявляет макрос CUP с версией своего API для DM.
// Без него (BYOND) всё ниже не определено и используется обычный DM-код.

#ifdef CUP
#if CUP >= 1
/// Есть нативный region_turfs(x, y, z, dir, width, height, dwidth, dheight, area):
/// турфы прямоугольника порта в том же порядке, что и цикл return_ordered_turfs().
#define CUP_REGIONS
#endif
#if CUP >= 2
/// Есть нативные gas_read_tile(смесь, турф), gas_tile_moles(турф), gas_total_moles(смесь),
/// gas_heat_capacity(смесь), gas_share(смеси).
#define CUP_GASES
#endif
#endif
