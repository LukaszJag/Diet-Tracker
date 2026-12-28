package com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNotesStorage;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class CalendarNotesAzureSync {

    private static final String TAG = "CalendarNotesAzureSync";
    private static boolean schemaEnsured = false;

    public interface SyncCallback {
        void onComplete(boolean updatedOrSuccess, String errorMessage);
    }

    public static void ensureSchemaOnce(Context context) {
        if (schemaEnsured) return;
        ensureSchema(context, null);
    }

    public static void ensureSchema(Context context, SyncCallback callback) {
        String q = CalendarNotesQueryMaker.ensureCalendarNotesSchemaQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.w(TAG, "Ensure schema failed: " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void pushNote(Context context, CalendarNote note, SyncCallback callback) {
        if (context == null || note == null) return;
        final Context appCtx = context.getApplicationContext();
        pushNoteInternal(appCtx, note, true, callback);
    }

    private static void pushNoteInternal(Context appCtx, CalendarNote note, boolean allowSchemaRetry, SyncCallback callback) {
        String query = CalendarNotesQueryMaker.upsertNoteQuery(note);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                CalendarNotesStorage.markClean(appCtx, note.getId());
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                String lower = errorMessage != null ? errorMessage.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("invalid object name") || lower.contains("calendar_notes"))) {
                    ensureSchema(appCtx, (ok, err) -> {
                        if (ok) {
                            pushNoteInternal(appCtx, note, false, callback);
                        } else if (callback != null) {
                            callback.onComplete(false, err != null ? err : errorMessage);
                        }
                    });
                } else {
                    Log.e(TAG, "Push note failed: " + errorMessage);
                    if (callback != null) callback.onComplete(false, errorMessage);
                }
            }
        });
    }

    public static void pushDirtyNotes(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();
        List<CalendarNote> dirty = CalendarNotesStorage.getDirtyNotes(appCtx);
        if (dirty.isEmpty()) {
            if (callback != null) callback.onComplete(true, null);
            return;
        }
        pushBatchInternal(appCtx, dirty, 0, true, callback);
    }

    public static void uploadAllLocalNotes(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();
        List<CalendarNote> all = CalendarNotesStorage.getAllNotesIncludingDeleted(appCtx);
        if (all.isEmpty()) {
            if (callback != null) callback.onComplete(true, null);
            return;
        }
        ensureSchema(appCtx, (ok, err) -> {
            if (!ok) {
                if (callback != null) callback.onComplete(false, err);
                return;
            }
            pushBatchInternal(appCtx, all, 0, false, callback);
        });
    }

    private static void pushBatchInternal(
            Context appCtx, List<CalendarNote> notes, int offset, boolean allowSchemaRetry, SyncCallback callback) {
        if (offset >= notes.size()) {
            if (callback != null) callback.onComplete(true, null);
            return;
        }
        int end = Math.min(offset + 50, notes.size());
        List<CalendarNote> chunk = notes.subList(offset, end);
        String query = CalendarNotesQueryMaker.upsertMultipleNotesQuery(chunk);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                List<String> ids = new ArrayList<>(chunk.size());
                for (CalendarNote n : chunk) ids.add(n.getId());
                CalendarNotesStorage.markCleanBatch(appCtx, ids);
                pushBatchInternal(appCtx, notes, end, allowSchemaRetry, callback);
            }

            @Override
            public void onFailure(String errorMessage) {
                String lower = errorMessage != null ? errorMessage.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("invalid object name") || lower.contains("calendar_notes"))) {
                    ensureSchema(appCtx, (ok, err) -> {
                        if (ok) {
                            pushBatchInternal(appCtx, notes, offset, false, callback);
                        } else if (callback != null) {
                            callback.onComplete(false, err != null ? err : errorMessage);
                        }
                    });
                } else {
                    Log.e(TAG, "Push batch failed: " + errorMessage);
                    if (callback != null) callback.onComplete(false, errorMessage);
                }
            }
        });
    }

    public static void pullFromAzure(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();
        String query = CalendarNotesQueryMaker.getAllNotesQuery();

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                List<CalendarNote> cloudList = new ArrayList<>();
                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String id = safeStr(row.getValue("note_id"), "");
                        String date = safeStr(row.getValue("note_date"), "");
                        if (id.isEmpty() || date.isEmpty()) continue;
                        if (date.length() > 10) date = date.substring(0, 10);

                        String title = safeStr(row.getValue("title"), "");
                        String desc = safeStr(row.getValue("description"), "");
                        String timeTxt = safeStr(row.getValue("note_time"), "");
                        String colorHex = safeStr(row.getValue("color_hex"), CalendarNote.DEFAULT_COLOR_HEX);
                        boolean isDone = parseBool(row.getValue("is_done"));
                        int sortOrder = parseInt(row.getValue("sort_order"));
                        boolean isDeleted = parseBool(row.getValue("is_deleted"));
                        long updatedMs = parseLong(row.getValue("client_updated_ms"));

                        cloudList.add(new CalendarNote(
                                id, date, title, desc, timeTxt, colorHex,
                                isDone, sortOrder, isDeleted, updatedMs));
                    }
                }
                boolean anyChanged = CalendarNotesStorage.mergeFromCloud(appCtx, cloudList);
                if (callback != null) callback.onComplete(anyChanged, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Pull from Azure failed: " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void syncNow(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();

        Runnable doPushAndPull = () -> pushDirtyNotes(appCtx, (pushOk, pushErr) ->
                pullFromAzure(appCtx, (updated, pullErr) -> {
                    String err = pushErr != null ? pushErr : pullErr;
                    if (callback != null) callback.onComplete(updated, err);
                }));

        if (!schemaEnsured) {
            ensureSchema(appCtx, (ok, err) -> doPushAndPull.run());
        } else {
            doPushAndPull.run();
        }
    }

    private static String safeStr(String s, String fallback) {
        if (s == null || "null".equalsIgnoreCase(s.trim())) return fallback;
        return s;
    }

    private static boolean parseBool(String s) {
        if (s == null) return false;
        String t = s.trim();
        return "1".equals(t) || "1.0".equals(t) || "true".equalsIgnoreCase(t);
    }

    private static int parseInt(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0;
        try {
            return Integer.parseInt(s.trim());
        } catch (Exception e) {
            try {
                return (int) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0;
            }
        }
    }

    private static long parseLong(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0L;
        try {
            return Long.parseLong(s.trim());
        } catch (Exception e) {
            try {
                return (long) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0L;
            }
        }
    }
}