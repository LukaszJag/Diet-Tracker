package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.notes_tool.Note;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NoteUrgencyOption;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.QueryMaker;

import org.junit.Test;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class NotesUrgencyTest {

    @Test
    public void urgencyOptionSerializationRoundTripPreservesFieldsAndPipeInLabel() {
        NoteUrgencyOption option = new NoteUrgencyOption("Urgent | Today", 85, "#ff1122", true);
        String encoded = option.toSettingValue();
        NoteUrgencyOption decoded = NoteUrgencyOption.fromSettingValue(encoded);

        assertNotNull(decoded);
        assertEquals("Urgent | Today", decoded.getLabel());
        assertEquals(85, decoded.getPriorityWeight());
        assertEquals("#FF1122", decoded.getColorHex());
        assertTrue(decoded.isDefault());
    }

    @Test
    public void defaultOptionsStartWithAsapAndEndWithNoUrgentScale() {
        List<NoteUrgencyOption> defaults = NoteUrgencyOption.getDefaultOptions();
        assertEquals(6, defaults.size());
        assertEquals("ASAP", defaults.get(0).getLabel());
        assertEquals("no urgent scale", defaults.get(defaults.size() - 1).getLabel());
        assertTrue(defaults.get(defaults.size() - 1).isDefault());
    }

    @Test
    public void normalizeRawUrgencyHandlesLegacyAndCustomValues() {
        assertEquals("no urgent scale", Note.normalizeRawUrgency(null));
        assertEquals("no urgent scale", Note.normalizeRawUrgency("0"));
        assertEquals("no urgent scale", Note.normalizeRawUrgency("false"));
        assertEquals("ASAP", Note.normalizeRawUrgency("1"));
        assertEquals("ASAP", Note.normalizeRawUrgency("true"));
        assertEquals("My Custom Priority", Note.normalizeRawUrgency("My Custom Priority"));
    }

    @Test
    public void queryMakerBuildsUnicodeSafeUrgencyInsertAndUpdate() {
        String insertSql = QueryMaker.insertNoteQuery(
                "Title", "Sub", "Desc", "Java ecosystem", "Java",
                "High | O'Clock", true, false, true, false, false, false,
                "2026-12-27 00:00:00", null);
        assertTrue(insertSql.contains("N'High | O''Clock'"));
        assertTrue(insertSql.contains("[is_urgently]"));

        String updateSql = QueryMaker.updateNoteQuery(
                10L, "Title", "Sub", "Desc", "Java ecosystem", "Java",
                "Day task", true, false, true, false, false, false, null);
        assertTrue(updateSql.contains("[is_urgently] = N'Day task'"));
    }

    @Test
    public void queryMakerBuildsUrgencySettingsSyncAndRenameSql() {
        Map<String, String> items = new LinkedHashMap<>();
        items.put("note_urgency_item_0", "90|#C62828|0|Critical");
        Map<String, String> renames = new LinkedHashMap<>();
        renames.put("Day task", "Today Focus");

        String sql = QueryMaker.saveNoteUrgencySettingsQuery(items, renames);
        assertTrue(sql.contains("DELETE FROM [diet_tracker_schema].[app_settings]"));
        assertTrue(sql.contains("note_urgency_item_0"));
        assertTrue(sql.contains("N'Critical'"));
        assertTrue(sql.contains("sp_executesql"));
        assertTrue(sql.contains("Today Focus"));

        String schemaSql = QueryMaker.ensureNotesUrgencySchemaQuery();
        assertTrue(schemaSql.contains("ALTER COLUMN [is_urgently] NVARCHAR(100) NULL"));
    }
}