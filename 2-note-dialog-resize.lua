if _G.__patch_nota_resize then return end
_G.__patch_nota_resize = true

local logger    = require("logger")
local UIManager = require("ui/uimanager")
local Event     = require("ui/event")
local Device    = require("device")
local Screen    = Device.screen

local ReaderHighlight = require("apps/reader/modules/readerhighlight")
local orig = ReaderHighlight.showHighlightNoteOrDialog

local TRANSLATIONS = {
    ["pt"] = {
        expand  = "Expandir",
        expand2 = "Expandir +",
        shrink  = "Encolher",
        del_note  = "Excluir nota",
        edit_note = "Editar nota",
        del_hl    = "Excluir destaque",
        hl_menu   = "Menu de destaque",
        title     = "Nota",
    },
    ["en"] = {
        expand  = "Expand",
        expand2 = "Expand +",
        shrink  = "Shrink",
        del_note  = "Delete note",
        edit_note = "Edit note",
        del_hl    = "Delete highlight",
        hl_menu   = "Highlight menu",
        title     = "Note",
    },
    ["es"] = {
        expand  = "Expandir",
        expand2 = "Expandir +",
        shrink  = "Reducir",
        del_note  = "Eliminar nota",
        edit_note = "Editar nota",
        del_hl    = "Eliminar resaltado",
        hl_menu   = "Menu de resaltado",
        title     = "Nota",
    },
    ["fr"] = {
        expand  = "Agrandir",
        expand2 = "Agrandir +",
        shrink  = "Reduire",
        del_note  = "Supprimer la note",
        edit_note = "Modifier la note",
        del_hl    = "Supprimer le surlignage",
        hl_menu   = "Menu de surlignage",
        title     = "Note",
    },
    ["de"] = {
        expand  = "Erweitern",
        expand2 = "Erweitern +",
        shrink  = "Verkleinern",
        del_note  = "Notiz loschen",
        edit_note = "Notiz bearbeiten",
        del_hl    = "Markierung loschen",
        hl_menu   = "Markierungsmenu",
        title     = "Notiz",
    },
    ["it"] = {
        expand  = "Espandi",
        expand2 = "Espandi +",
        shrink  = "Riduci",
        del_note  = "Elimina nota",
        edit_note = "Modifica nota",
        del_hl    = "Elimina evidenziazione",
        hl_menu   = "Menu evidenziazione",
        title     = "Nota",
    },
}

local function getT()
    local lang = G_reader_settings and G_reader_settings:readSetting("language") or "en"
    logger.info("PATCH nota: idioma detectado = " .. tostring(lang))
    local code = lang and lang:sub(1, 2):lower() or "en"
    logger.info("PATCH nota: codigo = " .. tostring(code))
    return TRANSLATIONS[code] or TRANSLATIONS["en"]
end

local SIZES = {
    { w = 0.80, h = 0.40 },
    { w = 0.92, h = 0.65 },
    { w = 0.98, h = 0.85 },
}

local function expandLabel(t, size_idx)
    if size_idx == 1 then return t.expand
    elseif size_idx == 2 then return t.expand2
    else return t.shrink
    end
end

local function makeDialog(self, index, ref, size_idx)
    local TextViewer = require("ui/widget/textviewer")
    local bookmark_note = self.ui.annotation.annotations[index].note
    local t  = getT()
    local sw = Screen:getWidth()
    local sh = Screen:getHeight()
    local size = SIZES[size_idx]

    local w = math.floor(math.min(sw, sh) * size.w)
    local h = math.floor(math.max(sw, sh) * size.h)

    local next_idx = (size_idx % #SIZES) + 1

    local function reopen(idx)
        UIManager:close(ref.tv)
        ref.tv = makeDialog(self, index, ref, idx)
        UIManager:show(ref.tv)
    end

    local tv = TextViewer:new{
        title     = t.title,
        show_menu = false,
        text      = bookmark_note,
        width     = w,
        height    = h,
        anchor    = function()
            return self:_getDialogAnchor(ref.tv, index)
        end,
        buttons_table = {
            {
                {
                    text     = expandLabel(t, size_idx),
                    callback = function() reopen(next_idx) end,
                },
            },
            {
                {
                    text = t.del_note,
                    callback = function()
                        UIManager:close(ref.tv)
                        local annotation = self.ui.annotation.annotations[index]
                        annotation.note = nil
                        self.ui:handleEvent(Event:new("AnnotationsModified",
                            { annotation, nb_highlights_added = 1, nb_notes_added = -1 }))
                        self:writePdfAnnotation("content", annotation, nil)
                        if self.view.highlight.note_mark then
                            UIManager:setDirty(self.dialog, "ui")
                        end
                    end,
                },
                {
                    text = t.edit_note,
                    callback = function()
                        UIManager:close(ref.tv)
                        self:editNote(index)
                    end,
                },
            },
            {
                {
                    text = t.del_hl,
                    callback = function()
                        UIManager:close(ref.tv)
                        self:deleteHighlight(index)
                    end,
                },
                {
                    text = t.hl_menu,
                    callback = function()
                        UIManager:close(ref.tv)
                        self:showHighlightDialog(index)
                    end,
                },
            },
        },
    }
    return tv
end

ReaderHighlight.showHighlightNoteOrDialog = function(self, index)
    local bookmark_note = self.ui.annotation.annotations[index].note
    if not bookmark_note then
        return orig(self, index)
    end

    local ref = {}
    ref.tv = makeDialog(self, index, ref, 1)
    UIManager:show(ref.tv)
end

logger.info("PATCH note-dialog-resize: aplicado")