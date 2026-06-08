# vim: set noet

SHELL := /bin/bash

OUTPUT := katawa

# --- Config ---
CC := $(if $(shell which mipsel-none-elf-gcc), mipsel-none-elf-gcc, mipsel-linux-gnu-gcc)
OBJCOPY := $(if $(shell which mipsel-none-elf-objcopy), mipsel-none-elf-objcopy, mipsel-linux-gnu-objcopy)
# .. could be also "py".
PYTHON := $(if $(shell which python3), python3, python)
MKPSXISO := mkpsxiso

CFLAGS :=\
-march=mips1 -mabi=32 -EL\
-mno-gpopt -mno-abicalls -fno-pic -mno-shared -mfp32\
-fno-builtin -fno-strict-aliasing -fno-stack-protector\
-ffreestanding -ffunction-sections -fomit-frame-pointer\
-Wno-attributes -G0 -O0 -g\
-I./psyq/include -I./nugget 

LDFLAGS :=\
-nostdlib -static\
-T./nugget/default.ld\
-T./nugget/ps-exe.ld\
-L./psyq/lib\
-Wl,--gc-sections\
-Wl,--oformat=elf32-tradlittlemips\
-march=mips1 -mabi=32 -EL\
-mno-abicalls -fno-pic -mno-shared -mfp32\
-ffreestanding

LIBS :=\
-Wl,--start-group\
-lapi -lc -lc2 -lcard -lcomb -lds -letc -lgpu -lgs -lgte\
-lgun -lhmd -lmath -lmcrd -lmcx -lpad -lpress -lsio\
-lsnd -lspu -ltap -lcd\
-Wl,--end-group

.PHONY: all link cdrom clean

C_FILES := $(wildcard *.c)
OBJS := $(patsubst %.c,bin/%.obj,$(C_FILES))

all: cdrom

bin/crt0.obj: nugget/common/crt0/crt0.s | bin
	$(CC) $(CFLAGS) -c nugget/common/crt0/crt0.s -o bin/crt0.obj

$(OBJS): bin/%.obj: %.c | bin
	$(CC) $(CFLAGS) -c $< -o $@

link: bin/crt0.obj $(OBJS) | bin
	$(CC) $^ -o bin/$(OUTPUT).elf $(LDFLAGS) $(LIBS)
	@echo "--------------------------"
	@echo "Build complete: $(OUTPUT).elf"
	@echo "--------------------------"

cdrom: link | bin
	$(OBJCOPY) -O binary bin/$(OUTPUT).elf CDROM/SCES_313.37
	$(PYTHON) scripts/buildXML.py -c CDROM -o CDROM/isoconfig.xml -prob $(OUTPUT) -pub 4LeafStudios -v KatawaShoujo
	$(MKPSXISO) -y ./CDROM/isoconfig.xml
	@echo "--------------------------"
	@echo "Build complete: $(OUTPUT).cue"
	@echo "--------------------------"

bin:
	mkdir -p $@

clean: | bin
	rm -rf bin
	rm -f CDROM/isoconfig.xml
