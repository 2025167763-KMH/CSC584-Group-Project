<%@page import="java.sql.Date"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.Connection"%>
<%@page import="java.time.DayOfWeek"%>
<%@page import="java.time.LocalDate"%>
<%@page import="java.time.temporal.TemporalAdjusters"%>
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

    String prefillRoomId = request.getParameter("roomId") != null ? request.getParameter("roomId").trim() : "";
    String prefillDate = request.getParameter("bookingDate") != null ? request.getParameter("bookingDate").trim() : "";
    String prefillTime = request.getParameter("bookTime") != null ? request.getParameter("bookTime").trim() : "";

    // Calculate current week's quota usage (Monday - Sunday)
    int maxWeeklyQuota = 6;
    int usedWeeklyHours = 0;
    LocalDate today = LocalDate.now();
    LocalDate weekStart = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    LocalDate weekEnd = today.with(TemporalAdjusters.nextOrSame(DayOfWeek.SUNDAY));

    Connection quotaConn = null;
    PreparedStatement quotaStmt = null;
    ResultSet quotaRs = null;
    try {
        quotaConn = DBConnection.getConnection();
        String quotaSql = "SELECT COUNT(*) AS WEEKLY_HOURS FROM BOOKINGS WHERE STUDENT_ID = ? AND BOOK_DATE BETWEEN ? AND ?";
        quotaStmt = quotaConn.prepareStatement(quotaSql);
        quotaStmt.setInt(1, loggedInStudentId);
        quotaStmt.setDate(2, Date.valueOf(weekStart));
        quotaStmt.setDate(3, Date.valueOf(weekEnd));
        quotaRs = quotaStmt.executeQuery();
        if (quotaRs.next()) {
            usedWeeklyHours = quotaRs.getInt("WEEKLY_HOURS");
        }
    } catch (Exception ignored) {
    } finally {
        if (quotaRs != null) try { quotaRs.close(); } catch (Exception ignored) {}
        if (quotaStmt != null) try { quotaStmt.close(); } catch (Exception ignored) {}
        if (quotaConn != null) try { quotaConn.close(); } catch (Exception ignored) {}
    }
    int remainingHours = Math.max(0, maxWeeklyQuota - usedWeeklyHours);

    // 1-hour time slots (start time value sent to BookingServlet vs. 1-hour range label)
    String[] slotValues = {
        "08:00", "09:00", "10:00", "11:00",
        "12:00", "13:00", "14:00", "15:00",
        "16:00", "17:00", "18:00", "19:00"
    };
    String[] slotDisplay = {
        "08:00 AM - 09:00 AM",
        "09:00 AM - 10:00 AM",
        "10:00 AM - 11:00 AM",
        "11:00 AM - 12:00 PM",
        "12:00 PM - 01:00 PM",
        "01:00 PM - 02:00 PM",
        "02:00 PM - 03:00 PM",
        "03:00 PM - 04:00 PM",
        "04:00 PM - 05:00 PM",
        "05:00 PM - 06:00 PM",
        "06:00 PM - 07:00 PM",
        "07:00 PM - 08:00 PM"
    };
%>

<jsp:include page="includes/header.jsp" />

<style>
    .booking-page {
        background-color: #f5f7fa;
        min-height: 65vh;
        padding: 45px 20px 60px;
    }

    .booking-page .booking-container {
        max-width: 1100px;
        margin: 0 auto;
    }

    .booking-page .page-header {
        background-color: #ff5a5f;
        color: #ffffff;
        padding: 28px 30px;
        border-radius: 12px;
        margin-bottom: 30px;
        box-shadow: 0 5px 15px rgba(255, 90, 95, 0.15);
        display: flex;
        flex-wrap: wrap;
        justify-content: space-between;
        align-items: center;
        gap: 15px;
    }

    .booking-page .page-header h1 {
        color: #ffffff;
        font-size: 28px;
        font-weight: 700;
        margin: 0 0 8px;
    }

    .booking-page .page-header p {
        color: #ffffff;
        margin: 0;
        font-size: 15px;
    }

    .booking-page .quota-badge {
        background-color: rgba(255, 255, 255, 0.18);
        border: 1px solid rgba(255, 255, 255, 0.35);
        color: #ffffff;
        padding: 10px 18px;
        border-radius: 10px;
        font-size: 14px;
        font-weight: 600;
        text-align: right;
    }

    .booking-page .quota-badge small {
        display: block;
        font-weight: 400;
        font-size: 12px;
        opacity: 0.9;
    }

    .booking-page .content-card {
        background-color: #ffffff;
        border-radius: 12px;
        padding: 30px;
        margin-bottom: 30px;
        box-shadow: 0 4px 16px rgba(0, 0, 0, 0.06);
    }

    .booking-page .content-card h2 {
        color: #203746;
        font-size: 22px;
        font-weight: 600;
        margin: 0 0 22px;
    }

    .booking-page label {
        font-weight: 600;
        color: #203746;
        font-size: 14px;
    }

    .booking-page .form-control {
        border-radius: 8px;
        border: 1px solid #dce1e7;
        height: 44px;
    }

    .booking-page .form-control:focus {
        border-color: #ff5a5f;
        box-shadow: 0 0 0 0.2rem rgba(255, 90, 95, 0.15);
    }

    .booking-page .btn-book {
        background-color: #ff5a5f;
        border-color: #ff5a5f;
        color: #ffffff;
        font-weight: 600;
        padding: 10px 26px;
        border-radius: 8px;
        transition: background-color 0.2s ease;
    }

    .booking-page .btn-book:hover {
        background-color: #e0484d;
        border-color: #e0484d;
        color: #ffffff;
    }

    .booking-page .table thead th {
        background-color: #f8f9fb;
        color: #203746;
        border-top: none;
        font-weight: 600;
        font-size: 14px;
    }

    .booking-page .table td {
        vertical-align: middle;
        color: #555555;
        font-size: 14px;
    }
</style>

<main class="booking-page">
    <div class="booking-container">

        <!-- Header Banner -->
        <section class="page-header">
            <div>
                <h1>Discussion Room Bookings</h1>
                <p>Reserve a 1-hour discussion slot or review your booking history.</p>
            </div>
            <div class="quota-badge">
                This Week's Quota: <%= usedWeeklyHours %> / <%= maxWeeklyQuota %> hrs
                <small><%= remainingHours %> hour<%= remainingHours == 1 ? "" : "s" %> remaining (<%= weekStart %> to <%= weekEnd %>)</small>
            </div>
        </section>

        <!-- Alert Messages -->
        <% String successMessage = (String) request.getAttribute("successMessage"); %>
        <% if (successMessage != null) { %>
            <div class="alert alert-success" role="alert"><%= successMessage %></div>
        <% } %>

        <% String errorMessage = (String) request.getAttribute("errorMessage"); %>
        <% if (errorMessage != null) { %>
            <div class="alert alert-danger" role="alert"><%= errorMessage %></div>
        <% } %>

        <!-- New Booking Form -->
        <section class="content-card">
            <h2>Book a Discussion Room (1-Hour Slot)</h2>
            <form action="${pageContext.request.contextPath}/BookingServlet" method="POST">
                <div class="row">
                    <div class="col-md-5 form-group">
                        <label for="roomId">Select Room</label>
                        <select class="form-control" id="roomId" name="roomId" required>
                            <option value="" disabled <%= prefillRoomId.isEmpty() ? "selected" : "" %>>-- Choose a room --</option>
                            <%
                                Connection roomConn = null;
                                PreparedStatement roomStmt = null;
                                ResultSet roomRs = null;
                                try {
                                    roomConn = DBConnection.getConnection();
                                    String roomsSql = "SELECT ROOM_ID, ROOM_NAME, ROOM_TYPE FROM ROOMS ORDER BY ROOM_NAME";
                                    roomStmt = roomConn.prepareStatement(roomsSql);
                                    roomRs = roomStmt.executeQuery();
                                    while (roomRs.next()) {
                                        int rId = roomRs.getInt("ROOM_ID");
                                        String rName = roomRs.getString("ROOM_NAME");
                                        String rType = roomRs.getString("ROOM_TYPE");
                                        boolean isSelected = prefillRoomId.equals(String.valueOf(rId));
                            %>
                                        <option value="<%= rId %>" <%= isSelected ? "selected" : "" %>><%= rName %> (<%= rType %>)</option>
                            <%
                                    }
                                } catch (Exception e) {
                            %>
                                    <option value="" disabled>Unable to load rooms</option>
                            <%
                                } finally {
                                    if (roomRs != null) try { roomRs.close(); } catch (Exception ignored) {}
                                    if (roomStmt != null) try { roomStmt.close(); } catch (Exception ignored) {}
                                    if (roomConn != null) try { roomConn.close(); } catch (Exception ignored) {}
                                }
                            %>
                        </select>
                    </div>

                    <div class="col-md-4 form-group">
                        <label for="bookingDate">Booking Date</label>
                        <input type="date" class="form-control" id="bookingDate" name="bookingDate"
                               value="<%= prefillDate %>" required>
                    </div>

                    <div class="col-md-3 form-group">
                        <label for="bookTime">1-Hour Time Slot</label>
                        <select class="form-control" id="bookTime" name="bookTime" required>
                            <option value="" disabled <%= prefillTime.isEmpty() ? "selected" : "" %>>-- Choose a slot --</option>
                            <%
                                for (int i = 0; i < slotValues.length; i++) {
                                    boolean isTimeSelected = prefillTime.equals(slotValues[i])
                                            || prefillTime.equals(slotValues[i] + ":00");
                            %>
                                    <option value="<%= slotValues[i] %>" <%= isTimeSelected ? "selected" : "" %>>
                                        <%= slotDisplay[i] %>
                                    </option>
                            <%
                                }
                            %>
                        </select>
                    </div>
                </div>

                <div class="mt-2">
                    <button type="submit" class="btn btn-book">
                        <i class="fa fa-calendar-check-o mr-1" aria-hidden="true"></i> Confirm Booking
                    </button>
                </div>
            </form>
        </section>

        <!-- Booking History Table -->
        <section class="content-card">
            <h2>My Booking History</h2>
            <div class="table-responsive">
                <table class="table table-hover mb-0">
                    <thead>
                        <tr>
                            <th>Booking ID</th>
                            <th>Room</th>
                            <th>Type</th>
                            <th>Booking Date</th>
                            <th>Booking Time</th>
                            <th>Action</th>
                        </tr>
                    </thead>
                    <tbody>
                        <%
                            boolean hasBookings = false;
                            Connection histConn = null;
                            PreparedStatement histStmt = null;
                            ResultSet histRs = null;
                            try {
                                histConn = DBConnection.getConnection();
                                String historySql =
                                    "SELECT b.BOOKING_ID, r.ROOM_NAME, r.ROOM_TYPE, b.BOOK_DATE, b.BOOK_TIME " +
                                    "FROM BOOKINGS b " +
                                    "JOIN ROOMS r ON b.ROOM_ID = r.ROOM_ID " +
                                    "WHERE b.STUDENT_ID = ? " +
                                    "ORDER BY b.BOOK_DATE DESC, b.BOOK_TIME DESC";
                                histStmt = histConn.prepareStatement(historySql);
                                histStmt.setInt(1, loggedInStudentId);
                                histRs = histStmt.executeQuery();

                                while (histRs.next()) {
                                    hasBookings = true;
                                    int bId = histRs.getInt("BOOKING_ID");
                                    String rName = histRs.getString("ROOM_NAME");
                                    String rType = histRs.getString("ROOM_TYPE");
                                    String bDate = String.valueOf(histRs.getObject("BOOK_DATE"));
                                    String bTime = String.valueOf(histRs.getObject("BOOK_TIME"));
                        %>
                                    <tr>
                                        <td>#<%= bId %></td>
                                        <td><%= rName %></td>
                                        <td><%= rType %></td>
                                        <td><%= bDate %></td>
                                        <td><%= bTime %></td>
                                        <td>
                                            <form action="${pageContext.request.contextPath}/BookingServlet" method="POST" style="display:inline;">
                                                <input type="hidden" name="action" value="cancel">
                                                <input type="hidden" name="bookingId" value="<%= bId %>">
                                                <button type="submit" class="btn btn-sm btn-outline-danger"
                                                        onclick="return confirm('Cancel booking #<%= bId %>?');">
                                                    Cancel
                                                </button>
                                            </form>
                                        </td>
                                    </tr>
                        <%
                                }
                            } catch (Exception e) {
                        %>
                                <tr>
                                    <td colspan="6" class="text-center text-danger">Error loading bookings: <%= e.getMessage() %></td>
                                </tr>
                        <%
                            } finally {
                                if (histRs != null) try { histRs.close(); } catch (Exception ignored) {}
                                if (histStmt != null) try { histStmt.close(); } catch (Exception ignored) {}
                                if (histConn != null) try { histConn.close(); } catch (Exception ignored) {}
                            }

                            if (!hasBookings) {
                        %>
                                <tr>
                                    <td colspan="6" class="text-center text-muted py-4">You have no room bookings yet.</td>
                                </tr>
                        <%
                            }
                        %>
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