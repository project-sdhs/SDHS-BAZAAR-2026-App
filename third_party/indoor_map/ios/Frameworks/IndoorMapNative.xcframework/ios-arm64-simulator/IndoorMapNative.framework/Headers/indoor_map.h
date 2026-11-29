#ifndef INDOOR_MAP_H
#define INDOOR_MAP_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
uint64_t indoor_map_create(void);
void indoor_map_destroy(uint64_t handle);
/* Reply is owned by caller and must be released with indoor_map_string_free. */
char *indoor_map_command(uint64_t handle, const char *json);
char *indoor_map_render(uint64_t handle);
/* layer: CAMetalLayer, must outlive attachment. All calls on the UI thread. */
char *indoor_map_attach_metal(uint64_t handle, void *layer);
void indoor_map_detach(uint64_t handle);
void indoor_map_string_free(char *reply);
#ifdef __cplusplus
}
#endif
#endif
