package com.lukaszjag.diet_tracker_android.tools.sql_tools;

import java.util.Collection;
import java.util.Map;

public class QueryMaker {
    public static String getAllProductTableLikeProductNameCaseInsensitive(String productData) {
        String escapedData = productData != null ? productData.replace("'", "''") : "";
        // Added N before string literal and applied LOWER to both sides:
        return "SELECT * FROM [diet_tracker_schema].[product_table] WHERE LOWER(product_name) LIKE LOWER(N'%" + escapedData + "%')";
    }

    public static String getAllProductsFromCalendarTableLikeDate(String date) {
        String escapedDate = date != null ? date.replace("'", "''") : "";
        return "SELECT * FROM [diet_tracker_schema].[calendar] WHERE day_date LIKE '%" + escapedDate + "%'";
    }

    // --- NOTES QUERIES ---

    // Fetches only ACTIVE notes (not deleted and not done)
    public static String getAllNotesQuery() {
        return "SELECT * FROM [diet_tracker_schema].[notes] WHERE (is_deleted = 0 OR is_deleted IS NULL) AND (is_done = 0 OR is_done IS NULL)";
    }

    // Fetches all HISTORY notes (either marked as done or deleted)
    public static String getAllHistoryNotesQuery() {
        return "SELECT * FROM [diet_tracker_schema].[notes] WHERE is_deleted = 1 OR is_done = 1";
    }

    // Mark note as done
    public static String markNoteAsDoneQuery(long id) {
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[notes] SET [is_done] = 1 WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    // Mark note as deleted (Soft delete)
    public static String markNoteAsDeletedQuery(long id) {
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[notes] SET [is_deleted] = 1 WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    public static String markNoteAsDoneQuery(long id, String completedDate) {
        String sqlCompleted = (completedDate == null || completedDate.trim().isEmpty())
                ? "NULL" : "'" + completedDate.replace("'", "''") + "'";
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[notes] SET [is_done] = 1, [date_completed] = "
                + sqlCompleted + " WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    public static String markNoteAsDeletedQuery(long id, String deletedDate) {
        String sqlDeleted = (deletedDate == null || deletedDate.trim().isEmpty())
                ? "NULL" : "'" + deletedDate.replace("'", "''") + "'";
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[notes] SET [is_deleted] = 1, [date_deleted] = "
                + sqlDeleted + " WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    // Restore note back to active
    public static String restoreNoteQuery(long id) {
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[notes] SET [is_deleted] = 0, [is_done] = 0, " +
                "[date_completed] = NULL, [date_deleted] = NULL WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    // Permanent deletion from database
    public static String deleteNotePermanentlyQuery(long id) {
        return "SET NOCOUNT ON; DELETE FROM [diet_tracker_schema].[notes] WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String created, String deadline) {
        return insertNoteQuery(title, subtitle, description, category, subcategory,
                isUrgently, isLearning, isGeneral, isToday, isToBuy, false, false, created, deadline);
    }

    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String created, String deadline) {

        String safeTitle = title != null ? title.replace("'", "''") : "";
        String safeSub = subtitle != null ? subtitle.replace("'", "''") : "";
        String safeDesc = description != null ? description.replace("'", "''") : "";
        String sqlCat = (category == null || category.trim().isEmpty())
                ? "NULL" : "N'" + category.replace("'", "''") + "'";
        String sqlSubcat = (subcategory == null || subcategory.trim().isEmpty())
                ? "NULL" : "N'" + subcategory.replace("'", "''") + "'";

        return "INSERT INTO [diet_tracker_schema].[notes] " +
                "([title], [subtitle], [description], [category], [subcategory], [is_urgently], [is_learning], " +
                "[is_general_to_do], [is_today_task], [is_to_buy_task], [is_weekly_task], [is_monthly_task], " +
                "[is_done], [is_deleted], [date_created], [date_deadline]) " +
                "VALUES (" +
                "N'" + safeTitle + "', " +
                "N'" + safeSub + "', " +
                "N'" + safeDesc + "', " +
                sqlCat + ", " +
                sqlSubcat + ", " +
                (isUrgently ? 1 : 0) + ", " +
                (isLearning ? 1 : 0) + ", " +
                (isGeneral ? 1 : 0) + ", " +
                (isToday ? 1 : 0) + ", " +
                (isToBuy ? 1 : 0) + ", " +
                (isWeekly ? 1 : 0) + ", " +
                (isMonthly ? 1 : 0) + ", " +
                "0, 0, " +
                "'" + created + "', " +
                (deadline == null || deadline.isEmpty() ? "NULL" : "'" + deadline + "'") +
                ");";
    }

    public static String insertMealToCalendarTable(
            String dayDate, String dayName, String mealName, double amountOfProduct,
            String productName, double kcal, double protein, double fat, double carbs,
            String timeOptional, String commentOptional, double kcalConsume,
            double carbsConsume, double fatConsume, double proteinConsume) {

        String autoGeneratedId = java.util.UUID.randomUUID().toString();

        return insertMealToCalendarTable(
                dayDate, dayName, mealName, amountOfProduct, productName,
                kcal, protein, fat, carbs, timeOptional, commentOptional,
                kcalConsume, carbsConsume, fatConsume, proteinConsume,
                autoGeneratedId
        );
    }

    public static String insertMealToCalendarTable(
            String dayDate, String dayName, String mealName, double amountOfProduct,
            String productName, double kcal, double protein, double fat, double carbs,
            String timeOptional, String commentOptional, double kcalConsume,
            double carbsConsume, double fatConsume, double proteinConsume,
            String rowId) {

        String sqlDayDate = (dayDate == null || dayDate.trim().isEmpty())
                ? "NULL" : "'" + dayDate.replace("'", "''") + "'";

        // ADDED N'...' TO PRESERVE POLISH LETTERS
        String sqlDayName = (dayName == null || dayName.trim().isEmpty())
                ? "NULL" : "N'" + dayName.replace("'", "''") + "'";
        String sqlMealName = (mealName == null || mealName.trim().isEmpty())
                ? "NULL" : "N'" + mealName.replace("'", "''") + "'";
        String sqlProductName = (productName == null || productName.trim().isEmpty())
                ? "NULL" : "N'" + productName.replace("'", "''") + "'";
        String sqlTime = (timeOptional == null || timeOptional.equalsIgnoreCase("none") || timeOptional.trim().isEmpty())
                ? "NULL" : "'" + timeOptional.replace("'", "''") + "'";
        String sqlComment = (commentOptional == null || commentOptional.equalsIgnoreCase("none") || commentOptional.trim().isEmpty())
                ? "NULL" : "N'" + commentOptional.replace("'", "''") + "'";
        String sqlRowId = (rowId == null || rowId.trim().isEmpty())
                ? "NULL" : "'" + rowId.replace("'", "''") + "'";

        return "INSERT INTO [diet_tracker_schema].[calendar]\n" +
                "([day_date], [day_name], [meal_name], [amount_of_product], [product_name],\n" +
                "[kcal], [protein], [fat], [carbs], [time_optional], [comment_optional],\n" +
                "[kcal_consume], [carbs_consume], [fat_consume], [protein_consume], [row_id])\n" +
                "VALUES (\n" +
                sqlDayDate + ",\n" +
                sqlDayName + ",\n" +
                sqlMealName + ",\n" +
                amountOfProduct + ",\n" +
                sqlProductName + ",\n" +
                kcal + ",\n" +
                protein + ",\n" +
                fat + ",\n" +
                carbs + ",\n" +
                sqlTime + ",\n" +
                sqlComment + ",\n" +
                kcalConsume + ",\n" +
                carbsConsume + ",\n" +
                fatConsume + ",\n" +
                proteinConsume + ",\n" +
                sqlRowId + "\n" +
                ");\n" +
                "SELECT 1 AS success;";
    }

    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String deadline) {
        return updateNoteQuery(id, title, subtitle, description, category, subcategory,
                isUrgently, isLearning, isGeneral, isToday, isToBuy, false, false, deadline);
    }

    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String deadline) {

        String safeTitle = title != null ? title.replace("'", "''") : "";
        String safeSub = subtitle != null ? subtitle.replace("'", "''") : "";
        String safeDesc = description != null ? description.replace("'", "''") : "";
        String sqlCat = (category == null || category.trim().isEmpty())
                ? "NULL" : "N'" + category.replace("'", "''") + "'";
        String sqlSubcat = (subcategory == null || subcategory.trim().isEmpty())
                ? "NULL" : "N'" + subcategory.replace("'", "''") + "'";

        return "SET NOCOUNT ON; " +
                "UPDATE [diet_tracker_schema].[notes] SET " +
                "[title] = N'" + safeTitle + "', " +
                "[subtitle] = N'" + safeSub + "', " +
                "[description] = N'" + safeDesc + "', " +
                "[category] = " + sqlCat + ", " +
                "[subcategory] = " + sqlSubcat + ", " +
                "[is_urgently] = " + (isUrgently ? 1 : 0) + ", " +
                "[is_learning] = " + (isLearning ? 1 : 0) + ", " +
                "[is_general_to_do] = " + (isGeneral ? 1 : 0) + ", " +
                "[is_today_task] = " + (isToday ? 1 : 0) + ", " +
                "[is_to_buy_task] = " + (isToBuy ? 1 : 0) + ", " +
                "[is_weekly_task] = " + (isWeekly ? 1 : 0) + ", " +
                "[is_monthly_task] = " + (isMonthly ? 1 : 0) + ", " +
                "[date_deadline] = " + (deadline == null || deadline.isEmpty() ? "NULL" : "'" + deadline + "'") + " " +
                "WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    public static String getAllAppSettingsQuery() {
        return "SELECT [setting_key], [setting_value] FROM [diet_tracker_schema].[app_settings]";
    }

    public static String upsertAppSettingQuery(String key, String value) {
        String safeKey = key != null ? key.replace("'", "''") : "";
        String safeVal = value != null ? value.replace("'", "''") : "";

        return "SET NOCOUNT ON; " +
                "MERGE [diet_tracker_schema].[app_settings] AS target " +
                "USING (SELECT N'" + safeKey + "' AS [setting_key], N'" + safeVal + "' AS [setting_value]) AS src " +
                "ON target.[setting_key] = src.[setting_key] " +
                "WHEN MATCHED THEN UPDATE SET [setting_value] = src.[setting_value], [updated_at] = GETDATE() " +
                "WHEN NOT MATCHED THEN INSERT ([setting_key], [setting_value]) VALUES (src.[setting_key], src.[setting_value]); " +
                "SELECT 1 AS success;";
    }

    public static String upsertMultipleAppSettingsQuery(Map<String, String> settings) {
        if (settings == null || settings.isEmpty()) {
            return "SELECT 1 AS success;";
        }

        StringBuilder sb = new StringBuilder("SET NOCOUNT ON; ");
        for (Map.Entry<String, String> entry : settings.entrySet()) {
            String safeKey = entry.getKey() != null ? entry.getKey().replace("'", "''") : "";
            String safeVal = entry.getValue() != null ? entry.getValue().replace("'", "''") : "";

            sb.append("MERGE [diet_tracker_schema].[app_settings] AS target ")
                    .append("USING (SELECT N'").append(safeKey).append("' AS [setting_key], N'").append(safeVal).append("' AS [setting_value]) AS src ")
                    .append("ON target.[setting_key] = src.[setting_key] ")
                    .append("WHEN MATCHED THEN UPDATE SET [setting_value] = src.[setting_value], [updated_at] = GETDATE() ")
                    .append("WHEN NOT MATCHED THEN INSERT ([setting_key], [setting_value]) VALUES (src.[setting_key], src.[setting_value]); ");
        }
        sb.append("SELECT 1 AS success;");
        return sb.toString();
    }

    public static String deleteAppSettingQuery(String key) {
        String safeKey = key != null ? key.replace("'", "''") : "";
        return "SET NOCOUNT ON; DELETE FROM [diet_tracker_schema].[app_settings] WHERE [setting_key] = N'" + safeKey + "'; SELECT 1 AS success;";
    }

    public static String deleteAppSettingsByPrefixQuery(String prefix) {
        String safePrefix = prefix != null ? prefix.replace("'", "''") : "";
        return "SET NOCOUNT ON; DELETE FROM [diet_tracker_schema].[app_settings] WHERE CHARINDEX(N'" + safePrefix + "', [setting_key]) = 1; SELECT 1 AS success;";
    }

    public static String deleteAppSettingsByKeysQuery(Collection<String> keys) {
        if (keys == null || keys.isEmpty()) {
            return "SELECT 1 AS success;";
        }
        StringBuilder sb = new StringBuilder("SET NOCOUNT ON; DELETE FROM [diet_tracker_schema].[app_settings] WHERE [setting_key] IN (");
        boolean first = true;
        for (String key : keys) {
            if (key == null) continue;
            if (!first) sb.append(", ");
            sb.append("N'").append(key.replace("'", "''")).append("'");
            first = false;
        }
        if (first) {
            return "SELECT 1 AS success;";
        }
        sb.append("); SELECT 1 AS success;");
        return sb.toString();
    }

    private static String buildCalendarRowWhereClause(
            String rowId, String dayDate, String mealName, String productName, double amount) {

        if (rowId != null && !rowId.trim().isEmpty() && !"null".equalsIgnoreCase(rowId.trim())) {
            return "[row_id] = '" + rowId.replace("'", "''") + "'";
        }

        StringBuilder where = new StringBuilder();
        String datePart = (dayDate != null && dayDate.length() >= 10) ? dayDate.substring(0, 10) : (dayDate != null ? dayDate : "");
        where.append("[day_date] LIKE '%").append(datePart.replace("'", "''")).append("%'");

        if (mealName == null || mealName.trim().isEmpty() || "null".equalsIgnoreCase(mealName.trim())) {
            where.append(" AND [meal_name] IS NULL");
        } else {
            where.append(" AND [meal_name] = N'").append(mealName.replace("'", "''")).append("'");
        }

        if (productName == null || productName.trim().isEmpty() || "null".equalsIgnoreCase(productName.trim())) {
            where.append(" AND [product_name] IS NULL");
        } else {
            where.append(" AND [product_name] = N'").append(productName.replace("'", "''")).append("'");
        }

        where.append(" AND ABS([amount_of_product] - ").append(amount).append(") < 0.01");
        return where.toString();
    }

    public static String updateMealInCalendarTable(
            String rowId,
            String oldDayDate,
            String oldMealName,
            String oldProductName,
            double oldAmount,
            String newMealName,
            double newAmountOfProduct,
            String newProductName,
            double newKcal,
            double newProtein,
            double newFat,
            double newCarbs,
            String newCommentOptional,
            double newKcalConsume,
            double newCarbsConsume,
            double newFatConsume,
            double newProteinConsume) {

        String sqlMealName = (newMealName == null || newMealName.trim().isEmpty())
                ? "NULL" : "N'" + newMealName.replace("'", "''") + "'";
        String sqlProductName = (newProductName == null || newProductName.trim().isEmpty())
                ? "NULL" : "N'" + newProductName.replace("'", "''") + "'";
        String sqlComment = (newCommentOptional == null || newCommentOptional.equalsIgnoreCase("none")
                || newCommentOptional.equalsIgnoreCase("null") || newCommentOptional.trim().isEmpty())
                ? "NULL" : "N'" + newCommentOptional.replace("'", "''") + "'";

        boolean hasRowId = rowId != null && !rowId.trim().isEmpty() && !"null".equalsIgnoreCase(rowId.trim());
        String updatePrefix = hasRowId
                ? "UPDATE [diet_tracker_schema].[calendar]"
                : "UPDATE TOP (1) [diet_tracker_schema].[calendar]";

        String whereClause = buildCalendarRowWhereClause(rowId, oldDayDate, oldMealName, oldProductName, oldAmount);

        return "SET NOCOUNT ON; " +
                updatePrefix + " SET " +
                "[meal_name] = " + sqlMealName + ", " +
                "[amount_of_product] = " + newAmountOfProduct + ", " +
                "[product_name] = " + sqlProductName + ", " +
                "[kcal] = " + newKcal + ", " +
                "[protein] = " + newProtein + ", " +
                "[fat] = " + newFat + ", " +
                "[carbs] = " + newCarbs + ", " +
                "[comment_optional] = " + sqlComment + ", " +
                "[kcal_consume] = " + newKcalConsume + ", " +
                "[carbs_consume] = " + newCarbsConsume + ", " +
                "[fat_consume] = " + newFatConsume + ", " +
                "[protein_consume] = " + newProteinConsume + " " +
                "WHERE " + whereClause + "; " +
                "SELECT 1 AS success;";
    }

    public static String deleteMealFromCalendarTable(
            String rowId, String dayDate, String mealName, String productName, double amount) {

        boolean hasRowId = rowId != null && !rowId.trim().isEmpty() && !"null".equalsIgnoreCase(rowId.trim());
        String deletePrefix = hasRowId
                ? "DELETE FROM [diet_tracker_schema].[calendar]"
                : "DELETE TOP (1) FROM [diet_tracker_schema].[calendar]";

        String whereClause = buildCalendarRowWhereClause(rowId, dayDate, mealName, productName, amount);

        return "SET NOCOUNT ON; " +
                deletePrefix + " WHERE " + whereClause + "; " +
                "SELECT 1 AS success;";
    }

    public static String getProductByExactNameCaseInsensitive(String productName) {
        String escapedName = productName != null ? productName.trim().replace("'", "''") : "";
        return "SELECT * FROM [diet_tracker_schema].[product_table] WHERE LOWER(product_name) = LOWER(N'" + escapedName + "')";
    }

    public static String insertProductToProductTable(
            String productName,
            String productBrand,
            double productPackageHas,
            double productMacroFor,
            double productKcal,
            double productProtein,
            double productFat,
            double productCarbs,
            String commentOptional) {

        String safeName = productName != null ? productName.trim().replace("'", "''") : "";
        String sqlProductName = "N'" + safeName + "'";

        String sqlProductBrand = (productBrand == null || productBrand.trim().isEmpty())
                ? "N''" : "N'" + productBrand.trim().replace("'", "''") + "'";

        String sqlComment = (commentOptional == null
                || commentOptional.trim().isEmpty()
                || commentOptional.trim().equalsIgnoreCase("none"))
                ? "NULL" : "N'" + commentOptional.trim().replace("'", "''") + "'";

        return "SET NOCOUNT ON; " +
                "INSERT INTO [diet_tracker_schema].[product_table] " +
                "([product_name], [product_brand], [product_package_has], [product_macro_for], " +
                "[product_kcal], [product_protein], [product_fat], [product_carbs], [comment_optional]) " +
                "VALUES (" +
                sqlProductName + ", " +
                sqlProductBrand + ", " +
                formatSqlNumber(productPackageHas) + ", " +
                formatSqlNumber(productMacroFor) + ", " +
                formatSqlNumber(productKcal) + ", " +
                formatSqlNumber(productProtein) + ", " +
                formatSqlNumber(productFat) + ", " +
                formatSqlNumber(productCarbs) + ", " +
                sqlComment +
                "); " +
                "SELECT 1 AS success;";
    }

    private static String formatSqlNumber(double value) {
        if (Math.abs(value - Math.rint(value)) < 1e-6) {
            return String.format(java.util.Locale.US, "%.0f", value);
        }
        return String.format(java.util.Locale.US, "%.2f", value);
    }
}
