package com.bibliospace.servlet;

import com.bibliospace.util.DBConnection;
import java.io.IOException;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.time.LocalDate;
import java.time.LocalTime;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/DashboardServlet")
public class DashboardServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        Integer studentId = (session != null) ? (Integer) session.getAttribute("studentId") : null;
        if (studentId == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        LocalDate today = LocalDate.now();
        LocalTime now = LocalTime.now();

        String nextBookingSql =
            "SELECT b.BOOKING_ID, r.ROOM_NAME, r.ROOM_TYPE, b.BOOK_DATE, b.BOOK_TIME " +
            "FROM BOOKINGS b " +
            "JOIN ROOMS r ON b.ROOM_ID = r.ROOM_ID " +
            "WHERE b.STUDENT_ID = ? " +
            "AND (b.BOOK_DATE > ? OR (b.BOOK_DATE = ? AND b.BOOK_TIME >= ?)) " +
            "ORDER BY b.BOOK_DATE ASC, b.BOOK_TIME ASC";

        Connection conn = null;
        PreparedStatement stmt = null;
        ResultSet rs = null;

        try {
            conn = DBConnection.getConnection();
            stmt = conn.prepareStatement(nextBookingSql);
            stmt.setInt(1, studentId);
            stmt.setDate(2, Date.valueOf(today));
            stmt.setDate(3, Date.valueOf(today));
            stmt.setTime(4, Time.valueOf(now));

            rs = stmt.executeQuery();
            if (rs.next()) {
                request.setAttribute("hasNextBooking", Boolean.TRUE);
                request.setAttribute("nextBookingId", rs.getInt("BOOKING_ID"));
                request.setAttribute("nextRoomName", rs.getString("ROOM_NAME"));
                request.setAttribute("nextRoomType", rs.getString("ROOM_TYPE"));
                request.setAttribute("nextBookDate", String.valueOf(rs.getObject("BOOK_DATE")));
                request.setAttribute("nextBookTime", String.valueOf(rs.getObject("BOOK_TIME")));
            } else {
                request.setAttribute("hasNextBooking", Boolean.FALSE);
            }

            request.getRequestDispatcher("dashboard.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("hasNextBooking", Boolean.FALSE);
            request.setAttribute("dashboardError", "Unable to load your next booking: " + e.getMessage());
            request.getRequestDispatcher("dashboard.jsp").forward(request, response);
        } finally {
            if (rs != null) try { rs.close(); } catch (Exception ignored) {}
            if (stmt != null) try { stmt.close(); } catch (Exception ignored) {}
            if (conn != null) try { conn.close(); } catch (Exception ignored) {}
        }
    }
}