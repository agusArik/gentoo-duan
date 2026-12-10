#!/bin/sh

IP=20

sshfs arik@192.168.0.$IP:/storage/emulated/0 /mnt/android -p 8022
