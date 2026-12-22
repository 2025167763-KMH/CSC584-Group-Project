<%@page import="java.sql.Connection"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.util.ArrayList"%>
<%@page import="java.util.HashMap"%>
<%@page import="java.util.LinkedHashMap"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Locale"%>
<%@page import="java.util.Map"%>
<%@page import="com.bibliospace.util.DBConnection"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%!
    private static final class RoomStat {
        int id;
        String name;
        String type;
        int totalBookings;
        int distinctDays;
    }
%>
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

    final int DAILY_SLOTS = 12; // 08:00 to 19:00 (1-hour slots)
    String[] hours = {
        "08:00", "09:00", "10:00", "11:00", "12:00", "13:00",
        "14:00", "15:00", "16:00", "17:00", "18:00", "19:00"
    };

    List<RoomStat> rooms = new ArrayList<RoomStat>();
    Map<Integer, Map<String, Integer>> heatMap = new HashMap<Integer, Map<String, Integer>>();
    Map<String, Integer> peakHours = new LinkedHashMap<String, Integer>();
    for (String h : hours) {
        peakHours.put(h, Integer.valueOf(0));
    }

    int maxCellCount = 1;
    int totalAllBookings = 0;

    Connection conn = null;
    PreparedStatement roomPs = null;
    ResultSet roomRs = null;
    PreparedStatement aggPs = null;
    ResultSet aggRs = null;
    PreparedStatement daysPs = null;
    ResultSet daysRs = null;

    try {
        conn = DBConnection.getConnection();

        String roomSql = "SELECT ROOM_ID, ROOM_NAME, ROOM_TYPE FROM APP.ROOMS ORDER BY ROOM_ID";
        roomPs = conn.prepareStatement(roomSql);
        roomRs = roomPs.executeQuery();
        while (roomRs.next()) {
            RoomStat r = new RoomStat();
            r.id = roomRs.getInt("ROOM_ID");
            r.name = roomRs.getString("ROOM_NAME");
            r.type = roomRs.getString("ROOM_TYPE");
            rooms.add(r);
            heatMap.put(Integer.valueOf(r.id), new HashMap<String, Integer>());
        }

        String aggSql = "SELECT ROOM_ID, BOOK_TIME, COUNT(*) AS CNT "
                + "FROM APP.BOOKINGS GROUP BY ROOM_ID, BOOK_TIME";
        aggPs = conn.prepareStatement(aggSql);
        aggRs = aggPs.executeQuery();
        while (aggRs.next()) {
            int rId = aggRs.getInt("ROOM_ID");
            String rawTime = String.valueOf(aggRs.getObject("BOOK_TIME"));
            String slotKey = rawTime.length() >= 5 ? rawTime.substring(0, 5) : rawTime;
            int cnt = aggRs.getInt("CNT");

            totalAllBookings += cnt;
            if (cnt > maxCellCount) {
                maxCellCount = cnt;
            }

            Map<String, Integer> roomSlots = heatMap.get(Integer.valueOf(rId));
            if (roomSlots != null) {
                Integer prev = roomSlots.get(slotKey);
                roomSlots.put(slotKey, Integer.valueOf((prev != null ? prev.intValue() : 0) + cnt));
            }
            if (peakHours.containsKey(slotKey)) {
                Integer prevHour = peakHours.get(slotKey);
                peakHours.put(slotKey, Integer.valueOf((prevHour != null ? prevHour.intValue() : 0) + cnt));
            }
            for (RoomStat r : rooms) {
                if (r.id == rId) {
                    r.totalBookings += cnt;
                }
            }
        }

        Map<Integer, Integer> distinctDaysByRoom = new HashMap<Integer, Integer>();
        String daysSql = "SELECT ROOM_ID, COUNT(DISTINCT BOOK_DATE) AS D_CNT FROM APP.BOOKINGS GROUP BY ROOM_ID";
        daysPs = conn.prepareStatement(daysSql);
        daysRs = daysPs.executeQuery();
        while (daysRs.next()) {
            distinctDaysByRoom.put(Integer.valueOf(daysRs.getInt("ROOM_ID")), Integer.valueOf(daysRs.getInt("D_CNT")));
        }
        for (RoomStat r : rooms) {
            Integer dCnt = distinctDaysByRoom.get(Integer.valueOf(r.id));
            r.distinctDays = (dCnt != null) ? dCnt.intValue() : 0;
        }
    } catch (Exception e) {
        e.printStackTrace();
    } finally {
        if (daysRs != null) try { daysRs.close(); } catch (Exception ignored) {}
        if (daysPs != null) try { daysPs.close(); } catch (Exception ignored) {}
        if (aggRs != null) try { aggRs.close(); } catch (Exception ignored) {}
        if (aggPs != null) try { aggPs.close(); } catch (Exception ignored) {}
        if (roomRs != null) try { roomRs.close(); } catch (Exception ignored) {}
        if (roomPs != null) try { roomPs.close(); } catch (Exception ignored) {}
        if (conn != null) try { conn.close(); } catch (Exception ignored) {}
    }

    String peakHourLabel = "N/A";
    int peakHourCount = 0;
    for (Map.Entry<String, Integer> entry : peakHours.entrySet()) {
        int val = entry.getValue().intValue();
        if (val > peakHourCount) {
            peakHourCount = val;
            peakHourLabel = entry.getKey() + ":00";
        }
    }

    StringBuilder chartLabels = new StringBuilder("[");
    StringBuilder chartData = new StringBuilder("[");
    for (int i = 0; i < hours.length; i++) {
        if (i > 0) {
            chartLabels.append(",");
            chartData.append(",");
        }
        chartLabels.append("'").append(hours[i]).append("'");
        chartData.append(peakHours.get(hours[i]).intValue());
    }
    chartLabels.append("]");
    chartData.append("]");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Biblio-Space | Usage Analytics</title>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css?family=Open+Sans:300,400,600,700">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/bootstrap.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/font-awesome-4.5.0/css/font-awesome.min.css">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        body { background-color: #f5f7fa; font-family: 'Open Sans', sans-serif; }
        .analytics-header {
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
        .kpi-box {
            border-left: 4px solid #ff5a5f;
            padding: 12px 18px;
            background: #f8f9fb;
            border-radius: 8px;
        }
        .heat-cell {
            text-align: center;
            font-weight: 600;
            font-size: 12px;
            min-width: 58px;
            border-radius: 4px;
        }
    </style>
</head>
<body>
    <div class="container py-5" style="max-width: 1200px;">
        <div class="analytics-header">
            <div>
                <h1 style="font-size: 26px; font-weight: 700; margin: 0;">Room Usage Analytics</h1>
                <p style="margin: 4px 0 0; opacity: 0.85;">Timeslot heatmap, room utilization %, and peak visitation hours</p>
            </div>
            <div class="d-flex" style="gap: 10px;">
                <a href="${pageContext.request.contextPath}/librarianDashboard.jsp" class="btn btn-light">
                    <i class="fa fa-arrow-left mr-1"></i> Dashboard
                </a>
                <a href="${pageContext.request.contextPath}/logout.jsp" class="btn btn-outline-light">
                    <i class="fa fa-sign-out mr-1"></i> Log Out
                </a>
            </div>
        </div>

        <div class="row mb-4">
            <div class="col-md-4 mb-3 mb-md-0">
                <div class="kpi-box">
                    <div class="text-muted small">Total Recorded Bookings</div>
                    <div class="h4 font-weight-bold mb-0" style="color: #203746;"><%= totalAllBookings %> slots</div>
                </div>
            </div>
            <div class="col-md-4 mb-3 mb-md-0">
                <div class="kpi-box">
                    <div class="text-muted small">Peak Visitation Hour</div>
                    <div class="h4 font-weight-bold mb-0" style="color: #203746;"><%= peakHourLabel %> (<%= peakHourCount %>)</div>
                </div>
            </div>
            <div class="col-md-4">
                <div class="kpi-box">
                    <div class="text-muted small">Daily Capacity Baseline</div>
                    <div class="h4 font-weight-bold mb-0" style="color: #203746;"><%= DAILY_SLOTS %> slots / room / day</div>
                </div>
            </div>
        </div>

        <!-- 1. Peak Visitation Hours Chart -->
        <div class="content-card">
            <h2 class="h5 font-weight-bold mb-3" style="color: #203746;">Peak Visitation Hours</h2>
            <canvas id="peakHoursChart" height="85"></canvas>
        </div>

        <!-- 2. Timeslot Heatmap -->
        <div class="content-card">
            <h2 class="h5 font-weight-bold mb-3" style="color: #203746;">Timeslot Booking Heatmap (Rooms &times; Start Time)</h2>
            <div class="table-responsive">
                <table class="table table-bordered table-sm mb-0">
                    <thead class="thead-light">
                        <tr>
                            <th>Room</th>
                            <% for (String h : hours) { %>
                                <th class="text-center"><%= h %></th>
                            <% } %>
                        </tr>
                    </thead>
                    <tbody>
                        <% for (RoomStat r : rooms) {
                            Map<String, Integer> slotMap = heatMap.get(Integer.valueOf(r.id));
                        %>
                            <tr>
                                <td><strong><%= r.name %></strong></td>
                                <% for (String h : hours) {
                                    Integer cntObj = (slotMap != null) ? slotMap.get(h) : null;
                                    int cnt = (cntObj != null) ? cntObj.intValue() : 0;
                                    double ratio = cnt == 0 ? 0.0 : (double) cnt / maxCellCount;
                                    String bg = cnt == 0
                                            ? "#f8f9fb"
                                            : "rgba(255, 90, 95, " + String.format(Locale.US, "%.2f", 0.18 + ratio * 0.72) + ")";
                                    String fg = ratio > 0.55 ? "#ffffff" : "#203746";
                                %>
                                    <td class="heat-cell" style="background-color: <%= bg %>; color: <%= fg %>;"><%= cnt %></td>
                                <% } %>
                            </tr>
                        <% } %>
                    </tbody>
                </table>
            </div>
        </div>

        <!-- 3. Room Utilization Percentage -->
        <div class="content-card">
            <h2 class="h5 font-weight-bold mb-3" style="color: #203746;">Room Utilization Percentage</h2>
            <div class="table-responsive">
                <table class="table table-hover mb-0">
                    <thead class="thead-light">
                        <tr>
                            <th>Room</th>
                            <th>Type</th>
                            <th>Booked Slots</th>
                            <th>Active Days</th>
                            <th>Utilization % (Active Days &times; <%= DAILY_SLOTS %>)</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% for (RoomStat r : rooms) {
                            int capacity = Math.max(1, r.distinctDays) * DAILY_SLOTS;
                            double utilPct = r.distinctDays == 0 ? 0.0 : (r.totalBookings * 100.0) / capacity;
                        %>
                            <tr>
                                <td><strong><%= r.name %></strong></td>
                                <td><%= r.type %></td>
                                <td><%= r.totalBookings %></td>
                                <td><%= r.distinctDays %></td>
                                <td style="min-width: 220px;">
                                    <div class="progress" style="height: 20px;">
                                        <div class="progress-bar" role="progressbar"
                                             style="width: <%= String.format(Locale.US, "%.1f", Math.min(100.0, utilPct)) %>%; background-color: #ff5a5f;">
                                            <%= String.format(Locale.US, "%.1f%%", utilPct) %>
                                        </div>
                                    </div>
                                </td>
                            </tr>
                        <% } %>
                    </tbody>
                </table>
            </div>
        </div>
    </div>

    <script>
        const ctx = document.getElementById('peakHoursChart').getContext('2d');
        new Chart(ctx, {
            type: 'bar',
            data: {
                labels: <%= chartLabels.toString() %>,
                datasets: [{
                    label: 'Bookings',
                    data: <%= chartData.toString() %>,
                    backgroundColor: '#203746',
                    borderRadius: 6
                }]
            },
            options: {
                responsive: true,
                scales: {
                    y: { beginAtZero: true, ticks: { precision: 0 } }
                }
            }
        });
    </script>
</body>
</html>