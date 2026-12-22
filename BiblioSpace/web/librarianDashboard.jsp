<%@page import="java.sql.Connection"%>
<%@page import="java.sql.Date"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.time.LocalDate"%>
<%@page import="com.bibliospace.util.DBConnection"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    String role = (String) session.getAttribute("role");
    Integer librarianId = (Integer) session.getAttribute("librarianId");
    if (librarianId == null || !"LIBRARIAN".equalsIgnoreCase(role)) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?error=unauthorized");
        return;
    }

    String fname = (String) session.getAttribute("librarianFname");
    String lname = (String) session.getAttribute("librarianLname");

    String filterDateParam = (String) request.getAttribute("filterDate");
    if (filterDateParam == null || filterDateParam.trim().isEmpty()) {
        filterDateParam = request.getParameter("filterDate");
    }

    LocalDate filterLocalDate;
    try {
        filterLocalDate = (filterDateParam != null && !filterDateParam.trim().isEmpty())
                ? LocalDate.parse(filterDateParam.trim())
                : LocalDate.now();
    } catch (Exception e) {
        filterLocalDate = LocalDate.now();
    }
    String filterDateStr = filterLocalDate.toString();

    String successMessage = (String) request.getAttribute("successMessage");
    String errorMessage = (String) request.getAttribute("errorMessage");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Biblio-Space | Librarian Dashboard</title>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css?family=Open+Sans:300,400,600,700">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/bootstrap.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/font-awesome-4.5.0/css/font-awesome.min.css">
    <style>
        body { background-color: #f5f7fa; font-family: 'Open Sans', sans-serif; }
        .lib-header {
            background-color: #203746;
            color: #ffffff;
            padding: 24px 30px;
            border-radius: 12px;
            margin-bottom: 28px;
            display: flex;
            justify-content: space-between;
            align-items: center;
            flex-wrap: wrap;
            gap: 15px;
        }
        .content-card {
            background: #ffffff;
            border-radius: 12px;
            padding: 26px 30px;
            margin-bottom: 28px;
            box-shadow: 0 4px 16px rgba(0, 0, 0, 0.06);
        }
        .content-card h2 {
            color: #203746;
            font-size: 20px;
            font-weight: 700;
            margin-bottom: 18px;
        }
        .btn-accent {
            background-color: #ff5a5f;
            border-color: #ff5a5f;
            color: #ffffff;
            font-weight: 600;
        }
        .btn-accent:hover { background-color: #e0484d; color: #ffffff; }
    </style>
</head>
<body>
    <div class="container py-5" style="max-width: 1150px;">
        <div class="lib-header">
            <div>
                <h1 style="font-size: 26px; font-weight: 700; margin: 0;">Librarian Dashboard</h1>
                <p style="margin: 4px 0 0; opacity: 0.85;">
                    Welcome, <%= (fname != null ? fname : "Librarian") %> <%= (lname != null ? lname : "") %> (ID #<%= librarianId %>)
                </p>
            </div>
            <div class="d-flex" style="gap: 10px;">
                <a href="${pageContext.request.contextPath}/analytics.jsp" class="btn btn-light font-weight-600">
                    <i class="fa fa-bar-chart mr-1"></i> Analytics
                </a>
                <a href="${pageContext.request.contextPath}/logout.jsp" class="btn btn-outline-light">
                    <i class="fa fa-sign-out mr-1"></i> Log Out
                </a>
            </div>
        </div>

        <% if (successMessage != null) { %>
            <div class="alert alert-success" role="alert"><%= successMessage %></div>
        <% } %>
        <% if (errorMessage != null) { %>
            <div class="alert alert-danger" role="alert"><%= errorMessage %></div>
        <% } %>

        <!-- 1. Update Room Status -->
        <div class="content-card">
            <h2><i class="fa fa-wrench mr-2 text-danger"></i>Update Room Status (Block / Maintenance)</h2>
            <form action="${pageContext.request.contextPath}/RoomStatusServlet" method="post">
                <div class="row align-items-end">
                    <div class="col-md-4 form-group mb-md-0">
                        <label><strong>Room</strong></label>
                        <select name="roomId" class="form-control" required>
                            <option value="" disabled selected>-- Select Room --</option>
                            <%
                                Connection roomConn = null;
                                PreparedStatement roomStmt = null;
                                ResultSet roomRs = null;
                                try {
                                    roomConn = DBConnection.getConnection();
                                    roomStmt = roomConn.prepareStatement("SELECT ROOM_ID, ROOM_NAME, ROOM_TYPE FROM APP.ROOMS ORDER BY ROOM_ID");
                                    roomRs = roomStmt.executeQuery();
                                    while (roomRs.next()) {
                            %>
                                        <option value="<%= roomRs.getInt("ROOM_ID") %>">
                                            <%= roomRs.getString("ROOM_NAME") %> (<%= roomRs.getString("ROOM_TYPE") %>)
                                        </option>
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
                    <div class="col-md-3 form-group mb-md-0">
                        <label><strong>Date</strong></label>
                        <input type="date" name="bookingDate" class="form-control" value="<%= filterDateStr %>" required>
                    </div>
                    <div class="col-md-3 form-group mb-md-0">
                        <label><strong>Status</strong></label>
                        <select name="roomStatus" class="form-control" required>
                            <option value="Maintenance">Maintenance (Block)</option>
                            <option value="Blocked">Blocked (Event/Reserved)</option>
                            <option value="Available">Available (Unblock)</option>
                        </select>
                    </div>
                    <div class="col-md-2 form-group mb-0">
                        <button type="submit" class="btn btn-accent btn-block">Update</button>
                    </div>
                </div>
            </form>
        </div>

        <!-- 2. Daily Schedule Viewer -->
        <div class="content-card">
            <div class="d-flex justify-content-between align-items-center flex-wrap mb-3" style="gap: 12px;">
                <h2 class="mb-0"><i class="fa fa-calendar mr-2 text-primary"></i>Daily Schedule (<%= filterDateStr %>)</h2>
                <form action="${pageContext.request.contextPath}/librarianDashboard.jsp" method="get" class="form-inline">
                    <input type="date" name="filterDate" class="form-control form-control-sm mr-2" value="<%= filterDateStr %>">
                    <button type="submit" class="btn btn-sm btn-dark">Filter Date</button>
                </form>
            </div>
            <div class="table-responsive">
                <table class="table table-hover mb-0">
                    <thead class="thead-light">
                        <tr>
                            <th>Booking ID</th>
                            <th>Time Slot</th>
                            <th>Room</th>
                            <th>Room Type</th>
                            <th>Student ID</th>
                            <th>Student Name</th>
                        </tr>
                    </thead>
                    <tbody>
                        <%
                            boolean hasRows = false;
                            Connection schedConn = null;
                            PreparedStatement schedStmt = null;
                            ResultSet schedRs = null;
                            String schedSql = "SELECT b.BOOKING_ID, b.BOOK_TIME, r.ROOM_NAME, r.ROOM_TYPE, "
                                    + "s.STUDENT_ID, s.STUDENT_FNAME, s.STUDENT_LNAME "
                                    + "FROM APP.BOOKINGS b "
                                    + "JOIN APP.ROOMS r ON b.ROOM_ID = r.ROOM_ID "
                                    + "JOIN APP.STUDENTS s ON b.STUDENT_ID = s.STUDENT_ID "
                                    + "WHERE b.BOOK_DATE = ? "
                                    + "ORDER BY b.BOOK_TIME, r.ROOM_NAME";
                            try {
                                schedConn = DBConnection.getConnection();
                                schedStmt = schedConn.prepareStatement(schedSql);
                                schedStmt.setDate(1, Date.valueOf(filterLocalDate));
                                schedRs = schedStmt.executeQuery();
                                while (schedRs.next()) {
                                    hasRows = true;
                        %>
                                    <tr>
                                        <td>#<%= schedRs.getInt("BOOKING_ID") %></td>
                                        <td><%= schedRs.getObject("BOOK_TIME") %></td>
                                        <td><strong><%= schedRs.getString("ROOM_NAME") %></strong></td>
                                        <td><%= schedRs.getString("ROOM_TYPE") %></td>
                                        <td><%= schedRs.getInt("STUDENT_ID") %></td>
                                        <td><%= schedRs.getString("STUDENT_FNAME") %> <%= schedRs.getString("STUDENT_LNAME") %></td>
                                    </tr>
                        <%
                                }
                            } catch (Exception e) {
                        %>
                                <tr><td colspan="6" class="text-danger">Error loading daily schedule.</td></tr>
                        <%
                            } finally {
                                if (schedRs != null) try { schedRs.close(); } catch (Exception ignored) {}
                                if (schedStmt != null) try { schedStmt.close(); } catch (Exception ignored) {}
                                if (schedConn != null) try { schedConn.close(); } catch (Exception ignored) {}
                            }
                            if (!hasRows) {
                        %>
                                <tr><td colspan="6" class="text-center text-muted py-4">No bookings found for <%= filterDateStr %>.</td></tr>
                        <%
                            }
                        %>
                    </tbody>
                </table>
            </div>
        </div>

        <!-- 3. Active Room Blocks & Maintenance -->
        <div class="content-card">
            <h2><i class="fa fa-ban mr-2 text-warning"></i>Active Room Blocks &amp; Maintenance</h2>
            <div class="table-responsive">
                <table class="table table-sm table-bordered mb-0">
                    <thead class="thead-light">
                        <tr>
                            <th>Room</th>
                            <th>Date</th>
                            <th>Status</th>
                        </tr>
                    </thead>
                    <tbody>
                        <%
                            boolean hasBlocks = false;
                            Connection blockConn = null;
                            PreparedStatement blockStmt = null;
                            ResultSet blockRs = null;
                            String blockSql = "SELECT r.ROOM_NAME, rs.BOOKINGDATE, rs.ROOMSTATUS "
                                    + "FROM APP.ROOMS_STATUS rs "
                                    + "JOIN APP.ROOMS r ON rs.ROOMID = r.ROOM_ID "
                                    + "ORDER BY rs.BOOKINGDATE DESC, r.ROOM_NAME";
                            try {
                                blockConn = DBConnection.getConnection();
                                blockStmt = blockConn.prepareStatement(blockSql);
                                blockRs = blockStmt.executeQuery();
                                while (blockRs.next()) {
                                    hasBlocks = true;
                                    String st = blockRs.getString("ROOMSTATUS");
                                    String badgeClass = "Blocked".equalsIgnoreCase(st) ? "badge-danger" : "badge-warning";
                        %>
                                    <tr>
                                        <td><%= blockRs.getString("ROOM_NAME") %></td>
                                        <td><%= blockRs.getObject("BOOKINGDATE") %></td>
                                        <td><span class="badge <%= badgeClass %>"><%= st %></span></td>
                                    </tr>
                        <%
                                }
                            } catch (Exception ignored) {
                            } finally {
                                if (blockRs != null) try { blockRs.close(); } catch (Exception ignored) {}
                                if (blockStmt != null) try { blockStmt.close(); } catch (Exception ignored) {}
                                if (blockConn != null) try { blockConn.close(); } catch (Exception ignored) {}
                            }
                            if (!hasBlocks) {
                        %>
                                <tr><td colspan="3" class="text-center text-muted py-3">No active room blocks or maintenance overrides.</td></tr>
                        <%
                            }
                        %>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</body>
</html>