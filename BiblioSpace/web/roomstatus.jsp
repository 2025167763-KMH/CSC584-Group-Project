<%@page import="java.sql.Connection"%>
<%@page import="java.sql.Date"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.time.LocalDate"%>
<%@page import="java.util.ArrayList"%>
<%@page import="java.util.HashMap"%>
<%@page import="java.util.HashSet"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
<%@page import="java.util.Set"%>
<%@page import="java.text.SimpleDateFormat"%>
<%@page import="com.bibliospace.util.DBConnection"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%!
    private static final class RoomRow {
        int id;
        String name;
        String type;
    }
%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    Integer loggedInStudentId = (Integer) session.getAttribute("studentId");
    if (loggedInStudentId == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    String dateParam = request.getParameter("date");
    if (dateParam == null || dateParam.trim().isEmpty()) {
        dateParam = request.getParameter("bookingDate");
    }

    LocalDate selectedDate;
    try {
        selectedDate = (dateParam != null && !dateParam.trim().isEmpty())
                ? LocalDate.parse(dateParam.trim())
                : LocalDate.now();
    } catch (Exception e) {
        selectedDate = LocalDate.now();
    }
    String selectedDateStr = selectedDate.toString();
    String selectedDateDisplay = new SimpleDateFormat("dd-MM-yyyy").format(Date.valueOf(selectedDate));

    String selectedRoomName = request.getParameter("roomName");
    if (selectedRoomName == null) {
        selectedRoomName = "";
    } else {
        selectedRoomName = selectedRoomName.trim();
    }
    String[] slots = {
        "08:00", "09:00", "10:00", "11:00", "12:00", "13:00",
        "14:00", "15:00", "16:00", "17:00", "18:00", "19:00"
    };

    List<RoomRow> allRooms = new ArrayList<RoomRow>();
    List<RoomRow> filteredRooms = new ArrayList<RoomRow>();
    Map<Integer, String> roomStatusMap = new HashMap<Integer, String>();
    Map<Integer, Set<String>> bookedSlotsMap = new HashMap<Integer, Set<String>>();

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        // 1. Load all rooms (for Room Name dropdown + filtered schedule rows)
        ps = conn.prepareStatement("SELECT ROOM_ID, ROOM_NAME, ROOM_TYPE FROM APP.ROOMS ORDER BY ROOM_NAME, ROOM_ID");
        rs = ps.executeQuery();
        while (rs.next()) {
            RoomRow r = new RoomRow();
            r.id = rs.getInt("ROOM_ID");
            r.name = rs.getString("ROOM_NAME");
            r.type = rs.getString("ROOM_TYPE");
            allRooms.add(r);
            if (selectedRoomName.isEmpty() || selectedRoomName.equalsIgnoreCase(r.name)) {
                filteredRooms.add(r);
            }
        }
        rs.close();
        rs = null;
        ps.close();
        ps = null;

        // 2. Load room status overrides (Maintenance / Blocked) for the selected date
        ps = conn.prepareStatement("SELECT ROOMID, ROOMSTATUS FROM APP.ROOMS_STATUS WHERE BOOKINGDATE = ?");
        ps.setDate(1, Date.valueOf(selectedDate));
        rs = ps.executeQuery();
        while (rs.next()) {
            roomStatusMap.put(Integer.valueOf(rs.getInt("ROOMID")), rs.getString("ROOMSTATUS"));
        }
        rs.close();
        rs = null;
        ps.close();
        ps = null;

        // 3. Load booked slots for the selected date
        ps = conn.prepareStatement("SELECT ROOM_ID, BOOK_TIME FROM APP.BOOKINGS WHERE BOOK_DATE = ?");
        ps.setDate(1, Date.valueOf(selectedDate));
        rs = ps.executeQuery();
        while (rs.next()) {
            Integer rId = Integer.valueOf(rs.getInt("ROOM_ID"));
            String rawTime = String.valueOf(rs.getObject("BOOK_TIME"));
            String slotKey = rawTime.length() >= 5 ? rawTime.substring(0, 5) : rawTime;
            Set<String> roomBooked = bookedSlotsMap.get(rId);
            if (roomBooked == null) {
                roomBooked = new HashSet<String>();
                bookedSlotsMap.put(rId, roomBooked);
            }
            roomBooked.add(slotKey);
        }
    } catch (Exception e) {
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception ignored) {}
        if (ps != null) try { ps.close(); } catch (Exception ignored) {}
        if (conn != null) try { conn.close(); } catch (Exception ignored) {}
    }
%>
<jsp:include page="includes/header.jsp" />
<style>
    .status-page {
        background-color: #f5f7fa;
        min-height: 65vh;
        padding: 40px 20px 60px;
    }
    .status-container {
        max-width: 1200px;
        margin: 0 auto;
    }
    .filter-card, .schedule-card {
        background: #ffffff;
        border-radius: 12px;
        padding: 24px 28px;
        margin-bottom: 24px;
        box-shadow: 0 4px 16px rgba(0, 0, 0, 0.06);
    }
    .btn-check-avail {
        background-color: #ff5a5f;
        border-color: #ff5a5f;
        color: #ffffff;
        font-weight: 600;
        height: 44px;
        border-radius: 8px;
    }
    .btn-check-avail:hover {
        background-color: #e0484d;
        border-color: #e0484d;
        color: #ffffff;
    }
    .slot-btn {
        display: inline-block;
        padding: 6px 10px;
        border-radius: 6px;
        font-size: 12px;
        font-weight: 600;
        text-decoration: none;
        white-space: nowrap;
    }
    .slot-free {
        background-color: #e8f7ee;
        color: #1e7e46;
        border: 1px solid #b7e4c7;
    }
    .slot-free:hover {
        background-color: #1e7e46;
        color: #ffffff;
        text-decoration: none;
    }
    .slot-booked {
        background-color: #fdecea;
        color: #c0392b;
        border: 1px solid #f5c6cb;
    }
    .slot-blocked {
        background-color: #fff3cd;
        color: #856404;
        border: 1px solid #ffeeba;
    }
    .legend-dot {
        display: inline-block;
        width: 13px;
        height: 13px;
        border-radius: 3px;
        margin-right: 5px;
        vertical-align: middle;
    }
</style>

<main class="status-page">
    <div class="status-container">
        <div class="filter-card">
            <form action="${pageContext.request.contextPath}/roomstatus.jsp" method="get">
                <div class="row align-items-end">
                    <div class="col-md-4 form-group mb-md-0">
                        <label for="date" style="font-weight: 600; color: #203746;">Select Date</label>
                        <input type="date" class="form-control" id="date" name="date" value="<%= selectedDateStr %>" required>
                    </div>
                    <div class="col-md-5 form-group mb-md-0">
                        <label for="roomName" style="font-weight: 600; color: #203746;">Room Name</label>
                        <select class="form-control" id="roomName" name="roomName">
                            <option value="" <%= selectedRoomName.isEmpty() ? "selected" : "" %>>All Rooms</option>
                            <%
                                for (RoomRow r : allRooms) {
                                    boolean isSelected = selectedRoomName.equalsIgnoreCase(r.name);
                            %>
                                    <option value="<%= r.name %>" <%= isSelected ? "selected" : "" %>><%= r.name %></option>
                            <%
                                }
                            %>
                        </select>
                    </div>
                    <div class="col-md-3 form-group mb-0">
                        <button type="submit" class="btn btn-check-avail btn-block">
                            <i class="fa fa-filter mr-1"></i> Check Availability
                        </button>
                    </div>
                </div>
            </form>
        </div>

        <div class="schedule-card">
            <div class="d-flex justify-content-between align-items-center flex-wrap mb-3" style="gap: 12px;">
                <div>
                    <h2 style="color: #203746; font-weight: 700; margin: 0;">Schedule for <%= selectedDateDisplay %></h2>
                    <p class="text-muted mb-0" style="font-size: 13px;">
                        Click any green slot to jump straight to booking with that time pre-filled.
                    </p>
                </div>
                <div style="font-size: 13px; color: #203746;">
                    <span class="mr-3"><span class="legend-dot" style="background:#e8f7ee;border:1px solid #b7e4c7;"></span>Available</span>
                    <span class="mr-3"><span class="legend-dot" style="background:#fdecea;border:1px solid #f5c6cb;"></span>Booked</span>
                    <span><span class="legend-dot" style="background:#fff3cd;border:1px solid #ffeeba;"></span>Maintenance / Blocked</span>
                </div>
            </div>

            <div class="table-responsive">
                <table class="table table-bordered mb-0">
                    <thead class="thead-light">
                        <tr>
                            <th style="min-width: 190px;">Room</th>
                            <% for (String slot : slots) { %>
                                <th class="text-center"><%= slot %></th>
                            <% } %>
                        </tr>
                    </thead>
                    <tbody>
                        <%
                            if (filteredRooms.isEmpty()) {
                        %>
                                <tr>
                                    <td colspan="<%= slots.length + 1 %>" class="text-center text-muted py-4">
                                        No rooms match the selected filter.
                                    </td>
                                </tr>
                        <%
                            } else {
                                for (RoomRow r : filteredRooms) {
                                    String overrideStatus = roomStatusMap.get(Integer.valueOf(r.id));
                                    boolean isRoomBlocked = overrideStatus != null
                                            && !"Available".equalsIgnoreCase(overrideStatus.trim());
                                    Set<String> roomBooked = bookedSlotsMap.get(Integer.valueOf(r.id));
                        %>
                                    <tr>
                                        <td>
                                            <strong><%= r.name %></strong><br>
                                            <small class="text-muted"><%= r.type %></small>
                                        </td>
                                        <%
                                            for (String slot : slots) {
                                                boolean isBooked = (roomBooked != null && roomBooked.contains(slot));
                                        %>
                                                <td class="text-center align-middle">
                                                    <% if (isRoomBlocked) { %>
                                                        <span class="slot-btn slot-blocked"><%= overrideStatus %></span>
                                                    <% } else if (isBooked) { %>
                                                        <span class="slot-btn slot-booked">Booked</span>
                                                    <% } else { %>
                                                        <a class="slot-btn slot-free"
                                                           href="${pageContext.request.contextPath}/mybooking.jsp?roomId=<%= r.id %>&amp;bookingDate=<%= selectedDateStr %>&amp;bookTime=<%= slot %>">
                                                            Free
                                                        </a>
                                                    <% } %>
                                                </td>
                                        <%
                                            }
                                        %>
                                    </tr>
                        <%
                                }
                            }
                        %>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</main>
<jsp:include page="includes/footer.jsp" />