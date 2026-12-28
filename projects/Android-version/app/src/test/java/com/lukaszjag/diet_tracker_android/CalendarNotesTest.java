package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud.CalendarNotesQueryMaker;

import org.junit.Test;

public class CalendarNotesTest {

    @Test
    public void calendarNoteSerializationAndFormattingWork() {
        CalendarNote note = new CalendarNote(
                "2026-12-09",
                "Rozmowa o prace",
                "Spotkanie online - Zespół O'Connor",
                "15:00 - 15:30",
                "ff1e88e5"
        );
        note.setDone(true);

        assertEquals("#E53935", CalendarNote.sanitizeColorHex(null));
        assertEquals("#1E88E5", CalendarNote.sanitizeColorHex("1e88e5"));
        assertEquals("15:00 - 15:30 Rozmowa o prace", note.getDisplayLine());

        CalendarNote decoded = CalendarNote.fromJsonObject(note.toJsonObject());
        assertNotNull(decoded);
        assertEquals(note.getId(), decoded.getId());
        assertEquals("2026-12-09", decoded.getDate());
        assertEquals("Rozmowa o prace", decoded.getTitle());
        assertEquals("15:00 - 15:30", decoded.getTimeText());
        assertTrue(decoded.isDone());
        assertFalse(decoded.isDeleted());
    }

    @Test
    public void queryMakerBuildsSafeAzureMergeAndSchemaSql() {
        String schemaSql = CalendarNotesQueryMaker.ensureCalendarNotesSchemaQuery();
        assertTrue(schemaSql.contains("[diet_tracker_schema].[calendar_notes]"));
        assertTrue(schemaSql.contains("CREATE TABLE"));

        CalendarNote note = new CalendarNote(
                "2026-12-09",
                "Rozmowa o prace",
                "Notatka z 'apostrofem' i ąęółśżźćń",
                "15:00 - 15:30",
                "#E53935"
        );
        String mergeSql = CalendarNotesQueryMaker.upsertNoteQuery(note);
        assertTrue(mergeSql.contains("MERGE [diet_tracker_schema].[calendar_notes]"));
        assertTrue(mergeSql.contains("N'Rozmowa o prace'"));
        assertTrue(mergeSql.contains("N'Notatka z ''apostrofem'' i ąęółśżźćń'"));
        assertTrue(mergeSql.contains("N'#E53935'"));

        String selectSql = CalendarNotesQueryMaker.getAllNotesQuery();
        assertTrue(selectSql.contains("CONVERT(VARCHAR(10), [note_date], 23)"));
    }
}