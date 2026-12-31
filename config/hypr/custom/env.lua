-- Lo de tu equipo: idioma y gráfica. Actualizar Remanso no toca este archivo.
hl.env("LANG", "en_US.UTF-8")
hl.env("LC_ALL", "en_US.UTF-8")
hl.env("LANGUAGE", "en_US:en")

-- Gráfica Intel: el video lo decodifica ella y no el procesador (menos calor y batería)
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")
