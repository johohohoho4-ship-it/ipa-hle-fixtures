#include <mach-o/dyld.h>
#include <mach-o/ldsyms.h>
#include <mach-o/loader.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "MetadataDump.h"

static const uint8_t *g_image_base;
static const uint8_t *g_image_end;

static bool md_in_image(const void *pointer) {
    const uint8_t *p = (const uint8_t *)pointer;
    return p >= g_image_base && p < g_image_end;
}

static const uint8_t *md_rel_direct(const uint8_t *field) {
    int32_t delta;
    memcpy(&delta, field, sizeof(delta));
    if (delta == 0) {
        return NULL;
    }
    const uint8_t *target = field + delta;
    return md_in_image(target) ? target : NULL;
}

static const uint8_t *md_rel_indirectable(const uint8_t *field) {
    int32_t delta;
    memcpy(&delta, field, sizeof(delta));
    if (delta == 0) {
        return NULL;
    }
    const uint8_t *target = field + (delta & ~1);
    if ((delta & 1) != 0) {
        uintptr_t slot = 0;
        memcpy(&slot, target, sizeof(slot));
        target = (const uint8_t *)slot;
    }
    return md_in_image(target) ? target : NULL;
}

static const char *md_context_name(const uint8_t *context) {
    const uint8_t *name = md_rel_direct(context + 8);
    return name ? (const char *)name : NULL;
}

static const char *md_kind_name(uint32_t kind) {
    switch (kind) {
        case 0: return "module";
        case 1: return "extension";
        case 2: return "anonymous";
        case 3: return "protocol";
        case 4: return "opaque_type";
        case 16: return "class";
        case 17: return "struct";
        case 18: return "enum";
        default: return "unknown";
    }
}

static void md_qualified_name(const uint8_t *context, char *out, size_t size) {
    uint32_t flags;
    memcpy(&flags, context, sizeof(flags));
    uint32_t kind = flags & 0x1F;
    const char *name = md_context_name(context);
    if (kind == 0) {
        snprintf(out, size, "%s", name ? name : "?");
        return;
    }
    const uint8_t *parent = md_rel_indirectable(context + 4);
    if (parent != NULL) {
        uint32_t parent_flags;
        memcpy(&parent_flags, parent, sizeof(parent_flags));
        if ((parent_flags & 0x1F) == 0) {
            const char *parent_name = md_context_name(parent);
            snprintf(out, size, "%s.%s", parent_name ? parent_name : "?", name ? name : "?");
            return;
        }
    }
    snprintf(out, size, "%s", name ? name : "?");
}

static void md_dump_fields(const char *type_name, const uint8_t *context) {
    const uint8_t *fields = md_rel_direct(context + 16);
    if (fields == NULL) {
        return;
    }
    uint16_t kind;
    uint16_t record_size;
    uint32_t count;
    memcpy(&kind, fields + 8, sizeof(kind));
    memcpy(&record_size, fields + 10, sizeof(record_size));
    memcpy(&count, fields + 12, sizeof(count));
    if (record_size != 12 || count > 256) {
        return;
    }
    for (uint32_t index = 0; index < count; index++) {
        const uint8_t *record = fields + 16 + index * record_size;
        uint32_t flags;
        memcpy(&flags, record, sizeof(flags));
        const uint8_t *mangled = md_rel_direct(record + 4);
        const uint8_t *name = md_rel_direct(record + 8);
        printf("MD_FIELD %s %s %s var=%u indirect=%u artificial=%u\n",
               type_name, name ? (const char *)name : "?",
               mangled ? (const char *)mangled : "?",
               (flags >> 1) & 1, flags & 1, (flags >> 2) & 1);
    }
}

static void md_dump_types(const uint8_t *section, unsigned long size) {
    unsigned long count = size / 4;
    printf("MD_SECTION types=%lu\n", count);
    for (unsigned long index = 0; index < count; index++) {
        const uint8_t *field = section + index * 4;
        int32_t raw;
        memcpy(&raw, field, sizeof(raw));
        if (raw == 0) {
            continue;
        }
        const uint8_t *context;
        int reference_kind = raw & 3;
        if (reference_kind == 0) {
            context = field + (raw & ~3);
        } else if (reference_kind == 1) {
            const uint8_t *slot = field + (raw & ~3);
            uintptr_t target = 0;
            if (md_in_image(slot)) {
                memcpy(&target, slot, sizeof(target));
            }
            context = (const uint8_t *)target;
        } else {
            printf("MD_TYPE unknown ? ref=%d\n", reference_kind);
            continue;
        }
        if (!md_in_image(context)) {
            printf("MD_TYPE unknown ? ref=%d\n", reference_kind);
            continue;
        }
        uint32_t flags;
        memcpy(&flags, context, sizeof(flags));
        uint32_t kind = flags & 0x1F;
        const char *name = md_context_name(context);
        printf("MD_TYPE %s %s\n", md_kind_name(kind), name ? name : "?");
        if (kind == 16 || kind == 17 || kind == 18) {
            md_dump_fields(name ? name : "?", context);
        }
    }
}

static void md_dump_conformances(const uint8_t *section, unsigned long size) {
    unsigned long count = size / 4;
    printf("MD_SECTION proto=%lu\n", count);
    for (unsigned long index = 0; index < count; index++) {
        const uint8_t *field = section + index * 4;
        int32_t raw;
        memcpy(&raw, field, sizeof(raw));
        if (raw == 0) {
            continue;
        }
        const uint8_t *conformance = field + raw;
        if (!md_in_image(conformance)) {
            printf("MD_PROTO ? : ? kind=0 cond=0 retro=0 unique=0\n");
            continue;
        }
        uint32_t flags;
        memcpy(&flags, conformance + 12, sizeof(flags));
        uint32_t type_kind = (flags >> 3) & 7;
        const uint8_t *protocol = md_rel_indirectable(conformance);
        char protocol_name[512];
        if (protocol != NULL && md_in_image(protocol)) {
            md_qualified_name(protocol, protocol_name, sizeof(protocol_name));
        } else {
            snprintf(protocol_name, sizeof(protocol_name), "?");
        }
        const uint8_t *type = NULL;
        if (type_kind == 0) {
            type = md_rel_indirectable(conformance + 4);
        } else if (type_kind == 1) {
            const uint8_t *slot = md_rel_indirectable(conformance + 4);
            uintptr_t target = 0;
            if (slot != NULL) {
                memcpy(&target, slot, sizeof(target));
            }
            type = (const uint8_t *)target;
        }
        char type_name[512];
        if (type != NULL && md_in_image(type)) {
            md_qualified_name(type, type_name, sizeof(type_name));
        } else if (type_kind == 2) {
            const uint8_t *text = md_rel_direct(conformance + 4);
            snprintf(type_name, sizeof(type_name), "%s", text ? (const char *)text : "?");
        } else {
            snprintf(type_name, sizeof(type_name), "?");
        }
        printf("MD_PROTO %s : %s kind=%u cond=%u retro=%u unique=%u\n",
               type_name, protocol_name, type_kind, (flags >> 8) & 0xFF,
               (flags >> 6) & 1, (flags >> 7) & 1);
    }
}

static const struct section_64 *md_find_section(const struct segment_command_64 *segment,
                                               const char *name) {
    const struct section_64 *section =
        (const struct section_64 *)((const uint8_t *)segment + sizeof(*segment));
    for (uint32_t index = 0; index < segment->nsects; index++) {
        if (strncmp(section[index].sectname, name, sizeof(section[index].sectname)) == 0) {
            return &section[index];
        }
    }
    return NULL;
}

void md_dump(void) {
    // Read our own image header. _dyld_get_image_header(0) is only the first
    // loaded image and is a dylib rather than this app in the simulator under
    // XCUITest, where it has no __PAGEZERO and no app Swift metadata sections.
    const struct mach_header_64 *header = &_mh_execute_header;
    if (header == NULL) {
        printf("MD_ERROR no_image\n");
        fflush(stdout);
        return;
    }
    printf("MD_HEADER ncmds=%u sizeofcmds=%u cputype=%u cpusubtype=%u filetype=%u\n",
           header->ncmds, header->sizeofcmds, header->cputype, header->cpusubtype, header->filetype);
    uint32_t image_count = _dyld_image_count();
    printf("MD_IMAGES count=%u\n", image_count);
    for (uint32_t image_index = 0; image_index < image_count && image_index < 8; image_index++) {
        const struct mach_header_64 *image_header =
            (const struct mach_header_64 *)_dyld_get_image_header(image_index);
        const char *image_name = _dyld_get_image_name(image_index);
        printf("MD_IMAGE %u name=%s hdr=%llu\n", image_index, image_name ? image_name : "?",
               (unsigned long long)(uintptr_t)image_header);
    }
    const uint8_t *cursor = (const uint8_t *)header + sizeof(*header);
    uintptr_t text_vmaddr = 0;
    bool text_found = false;
    uint64_t last_vmaddr = 0;
    for (uint32_t index = 0; index < header->ncmds; index++) {
        const struct load_command *command = (const struct load_command *)cursor;
        if (command->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *segment = (const struct segment_command_64 *)cursor;
            printf("MD_SEG %s nsects=%u vmaddr=%llu\n", segment->segname, segment->nsects,
                   (unsigned long long)segment->vmaddr);
            const struct section_64 *sections =
                (const struct section_64 *)((const uint8_t *)segment + sizeof(*segment));
            for (uint32_t section_index = 0; section_index < segment->nsects; section_index++) {
                printf("MD_SECT %s %s size=%llu\n", segment->segname, sections[section_index].sectname,
                       (unsigned long long)sections[section_index].size);
            }
            if (strncmp(segment->segname, "__TEXT", sizeof(segment->segname)) == 0) {
                text_vmaddr = segment->vmaddr;
                text_found = true;
            }
            if (segment->vmaddr + segment->vmsize > last_vmaddr) {
                last_vmaddr = segment->vmaddr + segment->vmsize;
            }
        }
        cursor += command->cmdsize;
    }
    if (!text_found) {
        printf("MD_ERROR no_text\n");
        fflush(stdout);
        return;
    }
    uintptr_t slide = (uintptr_t)header - text_vmaddr;
    g_image_base = (const uint8_t *)header;
    g_image_end = (const uint8_t *)(slide + last_vmaddr);

    const struct section_64 *types_section = NULL;
    const struct section_64 *fieldmd_section = NULL;
    const struct section_64 *proto_section = NULL;
    cursor = (const uint8_t *)header + sizeof(*header);
    for (uint32_t index = 0; index < header->ncmds; index++) {
        const struct load_command *command = (const struct load_command *)cursor;
        if (command->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *segment = (const struct segment_command_64 *)cursor;
            if (types_section == NULL) {
                types_section = md_find_section(segment, "__swift5_types");
            }
            if (fieldmd_section == NULL) {
                fieldmd_section = md_find_section(segment, "__swift5_fieldmd");
            }
            if (proto_section == NULL) {
                proto_section = md_find_section(segment, "__swift5_proto");
            }
        }
        cursor += command->cmdsize;
    }
    if (types_section == NULL || proto_section == NULL) {
        printf("MD_ERROR sections types=%d proto=%d\n",
               types_section != NULL, proto_section != NULL);
        fflush(stdout);
        return;
    }
    const uint8_t *types = (const uint8_t *)(types_section->addr + slide);
    const uint8_t *proto = (const uint8_t *)(proto_section->addr + slide);
    printf("MD_SECTIONS fieldmd=%llu\n",
           fieldmd_section ? (unsigned long long)fieldmd_section->size : 0ULL);
    md_dump_types(types, (unsigned long)types_section->size);
    md_dump_conformances(proto, (unsigned long)proto_section->size);
    printf("MD_DONE\n");
    fflush(stdout);
}
