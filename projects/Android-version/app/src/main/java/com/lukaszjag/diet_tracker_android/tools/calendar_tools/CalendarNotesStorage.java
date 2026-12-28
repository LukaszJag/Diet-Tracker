package com.lukaszjag.diet_tracker_android.tools.calendar_tools;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

public class CalendarNotesStorage {

    private static final String TAG = "CalendarNotesStorage";
    private static final String DIR_NAME = "calendar_notes";
    private static final String FILE_NAME = "calendar_notes.json";
    private static final String PREFS_NAME = "CalendarNotesPrefs";
    private static final String KEY_UI_STYLE_MODE = "ui_style_mode";
    private static final String KEY_LAST_COLOR_HEX = "last_note_color_hex";
    private static final String KEY_DIRTY_IDS_JSON = "dirty_note_ids_json";

    public static final int STYLE_DARK_COLORNOTE = 0;
    public static final int STYLE_APP_THEME = 1;

    private static Map<String, CalendarNote> cachedNotes = null;

    private static SharedPreferences getPrefs(Context context) {
        return context.getApplicationContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    private static File getStorageFile(Context context) {
        File dir = new File(context.getApplicationContext().getFilesDir(), DIR_NAME);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, FILE_NAME);
    }

    public static int getUiStyleMode(Context context) {
        return getPrefs(context).getInt(KEY_UI_STYLE_MODE, STYLE_DARK_COLORNOTE);
    }

    public static void setUiStyleMode(Context context, int mode) {
        getPrefs(context).edit().putInt(KEY_UI_STYLE_MODE, mode).apply();
    }

    public static String getLastUsedColorHex(Context context) {
        String raw = getPrefs(context).getString(KEY_LAST_COLOR_HEX, CalendarNote.DEFAULT_COLOR_HEX);
        return CalendarNote.sanitizeColorHex(raw);
    }

    public static void setLastUsedColorHex(Context context, String colorHex) {
        getPrefs(context).edit().putString(KEY_LAST_COLOR_HEX, CalendarNote.sanitizeColorHex(colorHex)).apply();
    }

    private static void ensureLoaded(Context context) {
        if (cachedNotes != null) return;
        cachedNotes = new LinkedHashMap<>();
        File file = getStorageFile(context);
        if (!file.exists()) return;

        try (FileInputStream fis = new FileInputStream(file);
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buf = new byte[4096];
            int len;
            while ((len = fis.read(buf)) != -1) {
                baos.write(buf, 0, len);
            }
            String json = new String(baos.toByteArray(), StandardCharsets.UTF_8);
            if (!json.trim().isEmpty()) {
                JSONArray arr = new JSONArray(json);
                for (int i = 0; i < arr.length(); i++) {
                    CalendarNote note = CalendarNote.fromJsonObject(arr.optJSONObject(i));
                    if (note != null) {
                        cachedNotes.put(note.getId(), note);
                    }
                }
            }
        } catch (Exception e) {
            Log.e(TAG, "Failed to read calendar notes JSON", e);
        }
    }

    private static void persistLocal(Context context) {
        JSONArray arr = new JSONArray();
        for (CalendarNote note : cachedNotes.values()) {
            arr.put(note.toJsonObject());
        }
        try (FileOutputStream fos = new FileOutputStream(getStorageFile(context))) {
            fos.write(arr.toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write calendar notes JSON", e);
        }
    }

    private static Set<String> loadDirtyIds(Context context) {
        Set<String> set = new HashSet<>();
        String raw = getPrefs(context).getString(KEY_DIRTY_IDS_JSON, "");
        if (raw != null && !raw.trim().isEmpty()) {
            try {
                JSONArray arr = new JSONArray(raw);
                for (int i = 0; i < arr.length(); i++) {
                    String id = arr.optString(i, "");
                    if (!id.trim().isEmpty()) set.add(id.trim());
                }
            } catch (Exception ignored) {}
        }
        return set;
    }

    private static void saveDirtyIds(Context context, Set<String> ids) {
        JSONArray arr = new JSONArray();
        for (String id : ids) arr.put(id);
        getPrefs(context).edit().putString(KEY_DIRTY_IDS_JSON, arr.toString()).apply();
    }

    public static synchronized List<CalendarNote> getNotesForDate(Context context, String sqlDate) {
        ensureLoaded(context);
        List<CalendarNote> result = new ArrayList<>();
        if (sqlDate == null || sqlDate.trim().isEmpty()) return result;
        String target = sqlDate.trim();
        for (CalendarNote note : cachedNotes.values()) {
            if (!note.isDeleted() && target.equals(note.getDate())) {
                result.add(note.copy());
            }
        }
        sortNotes(result);
        return result;
    }

    public static synchronized Map<String, List<CalendarNote>> getNotesByDateRange(
            Context context, String startSqlDate, String endSqlDate) {
        ensureLoaded(context);
        Map<String, List<CalendarNote>> grouped = new LinkedHashMap<>();
        for (CalendarNote note : cachedNotes.values()) {
            if (note.isDeleted()) continue;
            String d = note.getDate();
            if (d.compareTo(startSqlDate) >= 0 && d.compareTo(endSqlDate) <= 0) {
                grouped.computeIfAbsent(d, k -> new ArrayList<>()).add(note.copy());
            }
        }
        for (List<CalendarNote> dayList : grouped.values()) {
            sortNotes(dayList);
        }
        return grouped;
    }

    public static synchronized List<CalendarNote> getAllActiveNotes(Context context) {
        ensureLoaded(context);
        List<CalendarNote> list = new ArrayList<>();
        for (CalendarNote note : cachedNotes.values()) {
            if (!note.isDeleted()) list.add(note.copy());
        }
        Collections.sort(list, (a, b) -> {
            int cmp = b.getDate().compareTo(a.getDate());
            if (cmp != 0) return cmp;
            return Integer.compare(a.getSortOrder(), b.getSortOrder());
        });
        return list;
    }

    public static synchronized List<CalendarNote> searchActiveNotes(Context context, String query) {
        ensureLoaded(context);
        String q = query != null ? query.trim().toLowerCase(Locale.ROOT) : "";
        List<CalendarNote> list = new ArrayList<>();
        for (CalendarNote note : cachedNotes.values()) {
            if (note.isDeleted()) continue;
            if (q.isEmpty()
                    || note.getDisplayLine().toLowerCase(Locale.ROOT).contains(q)
                    || note.getDescription().toLowerCase(Locale.ROOT).contains(q)
                    || note.getDate().contains(q)) {
                list.add(note.copy());
            }
        }
        Collections.sort(list, (a, b) -> {
            int cmp = b.getDate().compareTo(a.getDate());
            if (cmp != 0) return cmp;
            return Integer.compare(a.getSortOrder(), b.getSortOrder());
        });
        return list;
    }

    public static synchronized List<CalendarNote> getAllNotesIncludingDeleted(Context context) {
        ensureLoaded(context);
        List<CalendarNote> list = new ArrayList<>(cachedNotes.size());
        for (CalendarNote note : cachedNotes.values()) {
            list.add(note.copy());
        }
        return list;
    }

    public static synchronized CalendarNote saveOrUpdateNote(Context context, CalendarNote note) {
        ensureLoaded(context);
        if (note == null) return null;
        CalendarNote stored = note.copy();
        stored.setClientUpdatedMs(System.currentTimeMillis());
        stored.setDeleted(false);
        if (stored.getSortOrder() == 0 && !cachedNotes.containsKey(stored.getId())) {
            int maxOrder = 0;
            for (CalendarNote existing : cachedNotes.values()) {
                if (!existing.isDeleted() && stored.getDate().equals(existing.getDate())) {
                    maxOrder = Math.max(maxOrder, existing.getSortOrder() + 1);
                }
            }
            stored.setSortOrder(maxOrder);
        }
        cachedNotes.put(stored.getId(), stored);
        persistLocal(context);

        Set<String> dirty = loadDirtyIds(context);
        dirty.add(stored.getId());
        saveDirtyIds(context, dirty);

        setLastUsedColorHex(context, stored.getColorHex());
        return stored.copy();
    }

    public static synchronized CalendarNote softDeleteNote(Context context, String noteId) {
        ensureLoaded(context);
        if (noteId == null || noteId.trim().isEmpty()) return null;
        CalendarNote existing = cachedNotes.get(noteId.trim());
        if (existing == null) return null;

        existing.setDeleted(true);
        existing.setClientUpdatedMs(System.currentTimeMillis());
        persistLocal(context);

        Set<String> dirty = loadDirtyIds(context);
        dirty.add(existing.getId());
        saveDirtyIds(context, dirty);
        return existing.copy();
    }

    public static synchronized List<CalendarNote> getDirtyNotes(Context context) {
        ensureLoaded(context);
        Set<String> dirty = loadDirtyIds(context);
        List<CalendarNote> list = new ArrayList<>();
        for (String id : dirty) {
            CalendarNote note = cachedNotes.get(id);
            if (note != null) {
                list.add(note.copy());
            }
        }
        return list;
    }

    public static synchronized void markClean(Context context, String noteId) {
        if (noteId == null) return;
        Set<String> dirty = loadDirtyIds(context);
        if (dirty.remove(noteId.trim())) {
            saveDirtyIds(context, dirty);
        }
    }

    public static synchronized void markCleanBatch(Context context, List<String> noteIds) {
        if (noteIds == null || noteIds.isEmpty()) return;
        Set<String> dirty = loadDirtyIds(context);
        boolean changed = false;
        for (String id : noteIds) {
            if (id != null && dirty.remove(id.trim())) {
                changed = true;
            }
        }
        if (changed) {
            saveDirtyIds(context, dirty);
        }
    }

    public static synchronized boolean mergeFromCloud(Context context, List<CalendarNote> cloudNotes) {
        ensureLoaded(context);
        if (cloudNotes == null) return false;
        Set<String> dirty = loadDirtyIds(context);
        boolean changed = false;
        boolean dirtyChanged = false;

        for (CalendarNote cloud : cloudNotes) {
            if (cloud == null) continue;
            String id = cloud.getId();
            CalendarNote local = cachedNotes.get(id);
            boolean isDirty = dirty.contains(id);

            if (cloud.isDeleted()) {
                if (local != null) {
                    if (!isDirty || cloud.getClientUpdatedMs() > local.getClientUpdatedMs()) {
                        cachedNotes.remove(id);
                        if (dirty.remove(id)) dirtyChanged = true;
                        changed = true;
                    }
                }
            } else {
                if (local == null) {
                    if (!isDirty) {
                        cachedNotes.put(id, cloud.copy());
                        changed = true;
                    }
                } else if (isDirty) {
                    if (cloud.getClientUpdatedMs() > local.getClientUpdatedMs()) {
                        cachedNotes.put(id, cloud.copy());
                        dirty.remove(id);
                        dirtyChanged = true;
                        changed = true;
                    }
                } else {
                    if (cloud.getClientUpdatedMs() > local.getClientUpdatedMs() || !local.contentEquals(cloud)) {
                        cachedNotes.put(id, cloud.copy());
                        changed = true;
                    }
                }
            }
        }

        if (dirtyChanged) {
            saveDirtyIds(context, dirty);
        }
        if (changed) {
            persistLocal(context);
        }
        return changed;
    }

    private static void sortNotes(List<CalendarNote> list) {
        Collections.sort(list, new Comparator<CalendarNote>() {
            @Override
            public int compare(CalendarNote a, CalendarNote b) {
                int cmp = Integer.compare(a.getSortOrder(), b.getSortOrder());
                if (cmp != 0) return cmp;
                return Long.compare(a.getClientUpdatedMs(), b.getClientUpdatedMs());
            }
        });
    }
}