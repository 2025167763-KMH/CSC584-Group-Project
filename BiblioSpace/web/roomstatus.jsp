<%@page import="java.util.LinkedHashMap"%>
<%@page import="java.util.ArrayList"%>
<%@page import="java.util.HashSet"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
<%@page import="java.util.Set"%>
<%@page import="java.sql.Date"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.Connection"%>
<%@page import="java.time.LocalDate"%>
<%@page import="com.bibliospace.util.DBConnection"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    Integer loggedInStudentId = (Integer) session.getAttribute("studentId");
    if (loggedInStudentId == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }

    String selectedDateParam = request.getParameter("filterDate");
    String selectedTypeParam = request.getParameter("roomType");

    LocalDate filterLocalDate;
    try {
        if (selectedDateParam != null && !selectedDateParam.trim().isEmpty()) {
            filterLocalDate = LocalDate.parse(selectedDateParam.trim());
        } else {
            filterLocalDate = LocalDate.now();
        }
    } catch (Exception e) {
        filterLocalDate = LocalDate.now();
    }
    String filterDateStr = filterLocalDate.toString();

    String selectedRoomType = (selectedTypeParam != null && !selectedTypeParam.trim().isEmpty())
            ? selectedTypeParam.trim()
            : "ALL";

    // Standard library operating slots (24-hour HH:mm:ss keys for matching BOOK_TIME, display labels for grid)
    String[] slotKeys = {
        "08:00:00", "09:00:00", "10:00:00", "11:00:00",
        "12:00:00", "13:00:00", "14:00:00", "15:00:00",
        "16:00:00", "17:00:00", "18:00:00", "19:00:00"
    };
    String[] slotLabels = {
        "08:00", "09:00", "10:00", "11:00",
        "12:00", "13:00", "14:00", "15:00",
        "16:00", "17:00", "18:00", "19:00"
    };
    String[] slotInputValues = {
        "08:00", "09:00", "10:00", "11:00",
        "12:00", "13:00", "14:00", "15:00",
        "16:00", "17:00", "18:00", "19:00"
    };

    List<String> roomTypes = new ArrayList<String>();
    // Each room entry holds: id, name, type
    List<String[]> filteredRooms = new ArrayList<String[]>();
    // Map<String roomId, Set<String> bookedTimes>
    Map<String, Set<String>> bookedMap = new LinkedHashMap<String, Set<String>>();
    String loadError = null;

    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        // 1. Load distinct room types for the filter dropdown
        String typeSql = "SELECT DISTINCT ROOM_TYPE FROM ROOMS ORDER BY ROOM_TYPE";
        stmt = conn.prepareStatement(typeSql);
        rs = stmt.executeQuery();
        while (rs.next()) {
            String rt = rs.getString("ROOM_TYPE");
            if (rt != null && !rt.trim().isEmpty()) {
                roomTypes.add(rt.trim());
            }
        }
        if (rs != null) { rs.close(); rs = null; }
        if (stmt != null) { stmt.close(); stmt = null; }

        // 2. Load rooms matching the selected room type
        String roomSql;
        if ("ALL".equalsIgnoreCase(selectedRoomType)) {
            roomSql = "SELECT ROOM_ID, ROOM_NAME, ROOM_TYPE FROM ROOMS ORDER BY ROOM_NAME";
            stmt = conn.prepareStatement(roomSql);
        } else {
            roomSql = "SELECT ROOM_ID, ROOM_NAME, ROOM_TYPE FROM ROOMS WHERE ROOM_TYPE = ? ORDER BY ROOM_NAME";
            stmt = conn.prepareStatement(roomSql);
            stmt.setString(1, selectedRoomType);
        }

        rs = stmt.executeQuery();
        while (rs.next()) {
            String rId = String.valueOf(rs.getInt("ROOM_ID"));
            String rName = rs.getString("ROOM_NAME") != null ? rs.getString("ROOM_NAME") : "";
            String rType = rs.getString("ROOM_TYPE") != null ? rs.getString("ROOM_TYPE") : "";
            filteredRooms.add(new String[]{rId, rName, rType});
            bookedMap.put(rId, new HashSet<String>());
        }
        if (rs != null) { rs.close(); rs = null; }
        if (stmt != null) { stmt.close(); stmt = null; }

        // 3. Load booked times for the selected date
        String bookingSql = "SELECT ROOM_ID, BOOK_TIME FROM BOOKINGS WHERE BOOK_DATE = ?";
        stmt = conn.prepareStatement(bookingSql);
        stmt.setDate(1, Date.valueOf(filterLocalDate));
        rs = stmt.executeQuery();
        while (rs.next()) {
            String rId = String.valueOf(rs.getInt("ROOM_ID"));
            Set<String> roomBookedSet = bookedMap.get(rId);
            if (roomBookedSet != null) {
                Object rawTime = rs.getObject("BOOK_TIME");
                if (rawTime != null) {
                    String tStr = rawTime.toString().trim();
                    if (tStr.length() == 5) {
                        tStr = tStr + ":00";
                    }
                    roomBookedSet.add(tStr);
                }
            }
        }
    } catch (Exception e) {
        loadError = "Unable to load room availability: " + e.getMessage();
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception ignored) {}
        if (stmt != null) try { stmt.close(); } catch (Exception ignored) {}
        if (conn != null) try { conn.close(); } catch (Exception ignored) {}
    }
%>

<jsp:include page="includes/header.jsp" />

<style>
    .status-page {
        background-color: #f5f7fa;
        min-height: 65vh;
        padding: 45px 20px 60px;
    }

    .status-page .status-container {
        max-width: 1200px;
        margin: 0 auto;
    }

    .status-page .page-header {
        background-color: #ff5a5f;
        color: #ffffff;
        padding: 28px 30px;
        border-radius: 12px;
        margin-bottom: 30px;
        box-shadow: 0 5px 15px rgba(255, 90, 95, 0.15);
    }

    .status-page .page-header h1 {
        color: #ffffff;
        font-size: 28px;
        font-weight: 700;
        margin: 0 0 8px;
    }

    .status-page .page-header p {
        color: #ffffff;
        margin: 0;
        font-size: 15px;
    }

    .status-page .content-card {
        background-color: #ffffff;
        border-radius: 12px;
        padding: 26px 30px;
        margin-bottom: 28px;
        box-shadow: 0 4px 16px rgba(0, 0, 0, 0.06);
    }

    .status-page label {
        font-weight: 600;
        color: #203746;
        font-size: 14px;
    }

    .status-page .form-control {
        border-radius: 8px;
        border: 1px solid #dce1e7;
        height: 44px;
    }

    .status-page .form-control:focus {
        border-color: #ff5a5f;
        box-shadow: 0 0 0 0.2rem rgba(255, 90, 95, 0.15);
    }

    .status-page .btn-filter {
        background-color: #ff5a5f;
        border-color: #ff5a5f;
        color: #ffffff;
        font-weight: 600;
        height: 44px;
        padding: 0 24px;
        border-radius: 8px;
    }

    .status-page .btn-filter:hover {
        background-color: #e0484d;
        border-color: #e0484d;
        color: #ffffff;
    }

    .status-page .legend-row {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        justify-content: space-between;
        gap: 12px;
        margin-bottom: 18px;
    }

    .status-page .legend-item {
        display: inline-flex;
        align-items: center;
        font-size: 13px;
        font-weight: 600;
        color: #203746;
        margin-right: 16px;
    }

    .status-page .legend-swatch {
        width: 14px;
        height: 14px;
        border-radius: 4px;
        display: inline-block;
        margin-right: 6px;
    }

    .status-page .swatch-free {
        background-color: #e6f7ed;
        border: 1px solid #28a745;
    }

    .status-page .swatch-booked {
        background-color: #fdeCEC;
        border: 1px solid #dc3545;
    }

    .status-page .timeline-table th,
    .status-page .timeline-table td {
        text-align: center;
        vertical-align: middle;
        padding: 10px 6px;
        font-size: 13px;
        min-width: 76px;
    }

    .status-page .timeline-table th.room-col,
    .status-page .timeline-table td.room-col {
        text-align: left;
        min-width: 190px;
        position: sticky;
        left: 0;
        background-color: #ffffff;
        z-index: 1;
        border-right: 2px solid #eef1f5;
    }

    .status-page .timeline-table thead th.room-col {
        background-color: #f8f9fb;
        z-index: 2;
    }

    .status-page .slot-free {
        display: inline-block;
        width: 100%;
        padding: 6px 4px;
        border-radius: 6px;
        background-color: #e6f7ed;
        color: #1e7e34;
        border: 1px solid #b7e4c7;
        font-weight: 600;
        font-size: 12px;
        text-decoration: none;
        transition: all 0.15s ease;
    }

    .status-page .slot-free:hover {
        background-color: #28a745;
        color: #ffffff;
        border-color: #28a745;
        text-decoration: none;
    }

    .status-page .slot-booked {
        display: inline-block;
        width: 100%;
        padding: 6px 4px;
        border-radius: 6px;
        background-color: #fdecEc;
        color: #b02a37;
        border: 1px solid #f5c2c7;
        font-weight: 600;
        font-size: 12px;
        cursor: not-allowed;
    }
</style>

<main class="status-page">
    <div class="status-container">

        <!-- Header Banner -->
        <section class="page-header">
            <h1>Room Availability Timeline</h1>
            <p>Filter by date and room type to check open time slots before booking.</p>
        </section>

        <% if (loadError != null) { %>
            <div class="alert alert-danger" role="alert"><%= loadError %></div>
        <% } %>

        <!-- Filter Controls -->
        <section class="content-card">
            <form action="${pageContext.request.contextPath}/roomstatus.jsp" method="GET">
                <div class="row align-items-end">
                    <div class="col-md-4 form-group mb-md-0">
                        <label for="filterDate">Select Date</label>
                        <input type="date" class="form-control" id="filterDate" name="filterDate"
                               value="<%= filterDateStr %>" required>
                    </div>

                    <div class="col-md-5 form-group mb-md-0">
                        <label for="roomType">Room Type</label>
                        <select class="form-control" id="roomType" name="roomType">
                            <option value="ALL" <%= "ALL".equalsIgnoreCase(selectedRoomType) ? "selected" : "" %>>
                                All Room Types
                            </option>
                            <% for (String rt : roomTypes) { %>
                                <option value="<%= rt %>" <%= rt.equalsIgnoreCase(selectedRoomType) ? "selected" : "" %>>
                                    <%= rt %>
                                </option>
                            <% } %>
                        </select>
                    </div>

                    <div class="col-md-3 form-group mb-0">
                        <button type="submit" class="btn btn-filter btn-block">
                            <i class="fa fa-filter mr-1" aria-hidden="true"></i> Check Availability
                        </button>
                    </div>
                </div>
            </form>
        </section>

        <!-- Timeline Grid -->
        <section class="content-card">
            <div class="legend-row">
                <div>
                    <h2 style="color: #203746; font-size: 20px; font-weight: 600; margin: 0;">
                        Schedule for <%= filterDateStr %>
                    </h2>
                    <small class="text-muted">Click any green slot to jump straight to booking with that time pre-filled.</small>
                </div>
                <div>
                    <span class="legend-item">
                        <span class="legend-swatch swatch-free"></span> Available
                    </span>
                    <span class="legend-item">
                        <span class="legend-swatch swatch-booked"></span> Booked
                    </span>
                </div>
            </div>

            <div class="table-responsive">
                <table class="table table-bordered timeline-table mb-0">
                    <thead>
                        <tr>
                            <th class="room-col">Room</th>
                            <% for (int i = 0; i < slotLabels.length; i++) { %>
                                <th><%= slotLabels[i] %></th>
                            <% } %>
                        </tr>
                    </thead>
                    <tbody>
                        <% if (filteredRooms.isEmpty()) { %>
                            <tr>
                                <td colspan="<%= slotLabels.length + 1 %>" class="text-center text-muted py-4">
                                    No rooms found for the selected filter.
                                </td>
                            </tr>
                        <% } else {
                            for (String[] room : filteredRooms) {
                                String rId = room[0];
                                String rName = room[1];
                                String rType = room[2];
                                Set<String> rBooked = bookedMap.get(rId);
                        %>
                                <tr>
                                    <td class="room-col">
                                        <strong><%= rName %></strong><br>
                                        <small class="text-muted"><%= rType %></small>
                                    </td>
                                    <% for (int s = 0; s < slotKeys.length; s++) {
                                        boolean isBooked = (rBooked != null && rBooked.contains(slotKeys[s]));
                                        if (isBooked) {
                                    %>
                                            <td><span class="slot-booked">Booked</span></td>
                                    <% } else {
                                            String bookUrl = request.getContextPath()
                                                    + "/mybooking.jsp?roomId=" + rId
                                                    + "&bookingDate=" + filterDateStr
                                                    + "&bookTime=" + slotInputValues[s];
                                    %>
                                            <td>
                                                <a href="<%= bookUrl %>" class="slot-free"
                                                   title="Book <%= rName %> on <%= filterDateStr %> at <%= slotLabels[s] %>">
                                                    Free
                                                </a>
                                            </td>
                                    <% }
                                    } %>
                                </tr>
                        <% }
                        } %>
                    </tbody>
                </table>
            </div>
        </section>

    </div>
</main>

<script>
    window.addEventListener("pageshow", function (event) {
        if (event.persisted) {
            window.location.reload();
        }
    });
</script>

<jsp:include page="includes/footer.jsp" />