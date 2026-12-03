FROM dockurr/windows:latest

COPY docker/patch_setupcomplete.py docker/patch_manual_install.py docker/legacy_partitions.py docker/patch_taskbar_search.py docker/patch_audio_visibility.py /tmp/
RUN python3 /tmp/patch_setupcomplete.py /run/answer.sh \
    && python3 /tmp/patch_manual_install.py /run/install.sh \
    && python3 /tmp/patch_taskbar_search.py /run/assets \
    && python3 /tmp/patch_audio_visibility.py /usr/share/novnc/app/audio.js \
    && cp /tmp/legacy_partitions.py /run/pc-free-legacy-partitions.py \
    && cp /tmp/patch_taskbar_search.py /run/pc-free-taskbar-search.py \
    && rm /tmp/patch_setupcomplete.py /tmp/patch_manual_install.py /tmp/legacy_partitions.py /tmp/patch_taskbar_search.py /tmp/patch_audio_visibility.py
