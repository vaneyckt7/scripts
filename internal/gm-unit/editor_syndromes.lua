-- Syndromes editor module for gui/gm-unit.
--@ module = true

local syndrome_util = require('syndrome-util')
local widgets = require('gui.widgets')
local base_editor = reqscript("internal/gm-unit/base_editor")
local unit_syndromes = reqscript("gui/unit-syndromes")

Editor_Syndromes = defclass(Editor_Syndromes, base_editor.Editor)
Editor_Syndromes.ATTRS{
    frame_title = "Syndromes editor"
}

function Editor_Syndromes:init()
    self:addviews{
        widgets.FilteredList{
            frame = {t=0, l=0, b=0},
            view_id = 'syndromes',
            on_submit = self:callback('toggle_syndrome'),
        },
    }
end

function Editor_Syndromes:has_syndrome(syndrome)
    return syndrome_util.findUnitSyndrome(self.target_unit, syndrome.id) ~= nil
end

function Editor_Syndromes:toggle_syndrome(_, choice)
    local syndrome = choice.syndrome
    if syndrome_util.eraseSyndromes(self.target_unit, syndrome.id) > 0 then return end
    syndrome_util.infectWithSyndrome(self.target_unit, syndrome)
    -- illnesses have no effect at quantity 0; 1000 is full strength
    for _, symptom in ipairs(syndrome_util.findUnitSyndrome(self.target_unit, syndrome.id).symptoms) do
        symptom.quantity = 1000
    end
end

function Editor_Syndromes:onOpen()
    local choices = {}
    for _, syndrome in ipairs(df.global.world.raws.mat_table.syndromes.all) do
        table.insert(choices, self:has_syndrome(syndrome) and 1 or #choices + 1, {
            text = {
                {text = function() return self:has_syndrome(syndrome) and '* ' or '  ' end},
                -- many syndromes share a name, so show the ID too
                ('%s (%d)'):format(unit_syndromes.getSyndromeName(syndrome), syndrome.id),
            },
            syndrome = syndrome,
        })
    end
    self.subviews.syndromes:setChoices(choices, 1)
    self.subviews.syndromes.edit:setFocus(true)
end
