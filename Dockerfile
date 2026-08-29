# WO-GATEWAY: gateway satu-pintu (1 port keluar) di depan app-sdgs + app-global.
# Config DI-COPY ke image -- BUKAN volume -- konsisten pola immutable-image kedua app
# (WO-DOCKER-UNAND/-GLOBAL).
FROM nginx:alpine

COPY conf/default.conf /etc/nginx/conf.d/default.conf

# nginx:alpine SUDAH menyimpangkan access.log/error.log ke /dev/stdout,/dev/stderr secara
# default (bawaan image resmi) -- default.conf di atas menegaskan ulang scr eksplisit,
# bukan bergantung diam-diam pada perilaku bawaan yg bisa berubah antar versi image.

EXPOSE 80
