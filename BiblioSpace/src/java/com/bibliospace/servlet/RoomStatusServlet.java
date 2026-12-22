package com.bibliospace.servlet;

import com.bibliospace.util.DBConnection;
import java.io.IOException;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/RoomStatusServlet")
public class RoomStatusServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        String role = (session != null) ? (String) session.getAttribute("role") : null;
        Integer librarianId = (session != null) ? (Integer) session.getAttribute("librarianId") : null;
        if (librarianId == null || !"LIBRARIAN".equalsIgnoreCase(role)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?error=unauthorized");
            return;
        }

        String roomIdRaw = request.getParameter("roomId");
        String bookingDateRaw = request.getParameter("bookingDate");
        String roomStatus = request.getParameter("roomStatus");

        if (roomIdRaw == null || roomIdRaw.trim().isEmpty()
                || bookingDateRaw == null || bookingDateRaw.trim().isEmpty()
                || roomStatus == null || roomStatus.trim().isEmpty()) {
            request.setAttribute("errorMessage", "Please select a room, date, and status.");
            request.getRequestDispatcher("librarianDashboard.jsp").forward(request, response);
            return;
        }

        int roomId;
        Date bookingDate;
        try {
            roomId = Integer.parseInt(roomIdRaw.trim());
            bookingDate = Date.valueOf(bookingDateRaw.trim());
        } catch (IllegalArgumentException e) {
            request.setAttribute("errorMessage", "Invalid room or date format.");
            request.getRequestDispatcher("librarianDashboard.jsp").forward(request, response);
            return;
        }

        roomStatus = roomStatus.trim();
        if (!"Available".equalsIgnoreCase(roomStatus)
                && !"Maintenance".equalsIgnoreCase(roomStatus)
                && !"Blocked".equalsIgnoreCase(roomStatus)) {
            request.setAttribute("errorMessage", "Invalid room status value.");
            request.getRequestDispatcher("librarianDashboard.jsp").forward(request, response);
            return;
        }

        String checkSql = "SELECT ROOMSTATUS FROM APP.ROOMS_STATUS WHERE ROOMID = ? AND BOOKINGDATE = ?";
        String insertSql = "INSERT INTO APP.ROOMS_STATUS (ROOMID, BOOKINGDATE, ROOMSTATUS) VALUES (?, ?, ?)";
        String updateSql = "UPDATE APP.ROOMS_STATUS SET ROOMSTATUS = ? WHERE ROOMID = ? AND BOOKINGDATE = ?";
        String deleteSql = "DELETE FROM APP.ROOMS_STATUS WHERE ROOMID = ? AND BOOKINGDATE = ?";

        try (Connection conn = DBConnection.getConnection()) {
            if ("Available".equalsIgnoreCase(roomStatus)) {
                try (PreparedStatement delStmt = conn.prepareStatement(deleteSql)) {
                    delStmt.setInt(1, roomId);
                    delStmt.setDate(2, bookingDate);
                    delStmt.executeUpdate();
                }
                request.setAttribute("successMessage",
                        "Room #" + roomId + " marked as Available on " + bookingDate + ".");
            } else {
                boolean exists;
                try (PreparedStatement checkStmt = conn.prepareStatement(checkSql)) {
                    checkStmt.setInt(1, roomId);
                    checkStmt.setDate(2, bookingDate);
                    try (ResultSet rs = checkStmt.executeQuery()) {
                        exists = rs.next();
                    }
                }

                if (exists) {
                    try (PreparedStatement updStmt = conn.prepareStatement(updateSql)) {
                        updStmt.setString(1, roomStatus);
                        updStmt.setInt(2, roomId);
                        updStmt.setDate(3, bookingDate);
                        updStmt.executeUpdate();
                    }
                } else {
                    try (PreparedStatement insStmt = conn.prepareStatement(insertSql)) {
                        insStmt.setInt(1, roomId);
                        insStmt.setDate(2, bookingDate);
                        insStmt.setString(3, roomStatus);
                        insStmt.executeUpdate();
                    }
                }
                request.setAttribute("successMessage",
                        "Room #" + roomId + " status updated to " + roomStatus + " on " + bookingDate + ".");
            }
        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Database error updating room status.");
        }

        request.setAttribute("filterDate", bookingDate.toString());
        request.getRequestDispatcher("librarianDashboard.jsp").forward(request, response);
    }
}