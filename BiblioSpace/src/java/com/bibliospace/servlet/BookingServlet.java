package com.bibliospace.servlet;

import com.bibliospace.util.DBConnection;
import java.io.IOException;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.sql.Types;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/BookingServlet")
public class BookingServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        Integer studentId = (session != null) ? (Integer) session.getAttribute("studentId") : null;
        if (studentId == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String action = request.getParameter("action");
        if ("cancel".equalsIgnoreCase(action)) {
            handleCancelBooking(request, response, studentId);
            return;
        }

        handleCreateBooking(request, response, studentId);
    }

    private void handleCreateBooking(HttpServletRequest request, HttpServletResponse response, int studentId)
            throws ServletException, IOException {

        String roomIdRaw = request.getParameter("roomId");
        String bookingDateRaw = request.getParameter("bookingDate");
        String bookTimeRaw = request.getParameter("bookTime");

        if (roomIdRaw == null || roomIdRaw.trim().isEmpty()
                || bookingDateRaw == null || bookingDateRaw.trim().isEmpty()
                || bookTimeRaw == null || bookTimeRaw.trim().isEmpty()) {
            request.setAttribute("errorMessage", "Please select a room, date, and booking time.");
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);
            return;
        }

        int roomId;
        Date bookDate;
        Time bookTime;

        try {
            roomId = Integer.parseInt(roomIdRaw.trim());
            bookDate = Date.valueOf(bookingDateRaw.trim());

            String trimmedTime = bookTimeRaw.trim();
            String normalizedTime = (trimmedTime.length() == 5) ? trimmedTime + ":00" : trimmedTime;
            bookTime = Time.valueOf(normalizedTime);
        } catch (IllegalArgumentException e) {
            request.setAttribute("errorMessage", "Invalid room, date, or time format.");
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);
            return;
        }

        String conflictSql = "SELECT BOOKING_ID FROM BOOKINGS WHERE ROOM_ID = ? AND BOOK_DATE = ? AND BOOK_TIME = ?";
        String insertSql = "INSERT INTO BOOKINGS (STUDENT_ID, ROOM_ID, LIBRARIAN_ID, BOOK_TIME, BOOK_DATE) VALUES (?, ?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement conflictStmt = conn.prepareStatement(conflictSql)) {
                conflictStmt.setInt(1, roomId);
                conflictStmt.setDate(2, bookDate);
                conflictStmt.setTime(3, bookTime);

                try (ResultSet rs = conflictStmt.executeQuery()) {
                    if (rs.next()) {
                        request.setAttribute("errorMessage", "That room is already booked for the selected date and time.");
                        request.getRequestDispatcher("mybooking.jsp").forward(request, response);
                        return;
                    }
                }
            }

            try (PreparedStatement insertStmt = conn.prepareStatement(insertSql)) {
                insertStmt.setInt(1, studentId);
                insertStmt.setInt(2, roomId);
                insertStmt.setNull(3, Types.INTEGER);
                insertStmt.setTime(4, bookTime);
                insertStmt.setDate(5, bookDate);
                insertStmt.executeUpdate();
            }

            request.setAttribute("successMessage", "Room booking confirmed!");
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Database error while creating booking: " + e.getMessage());
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);
        }
    }

    private void handleCancelBooking(HttpServletRequest request, HttpServletResponse response, int studentId)
            throws ServletException, IOException {

        String bookingIdRaw = request.getParameter("bookingId");
        if (bookingIdRaw == null || bookingIdRaw.trim().isEmpty()) {
            request.setAttribute("errorMessage", "Invalid booking selection.");
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);
            return;
        }

        int bookingId;
        try {
            bookingId = Integer.parseInt(bookingIdRaw.trim());
        } catch (NumberFormatException e) {
            request.setAttribute("errorMessage", "Invalid booking ID.");
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);
            return;
        }

        String deleteSql = "DELETE FROM BOOKINGS WHERE BOOKING_ID = ? AND STUDENT_ID = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement stmt = conn.prepareStatement(deleteSql)) {

            stmt.setInt(1, bookingId);
            stmt.setInt(2, studentId);

            int rowsDeleted = stmt.executeUpdate();
            if (rowsDeleted > 0) {
                request.setAttribute("successMessage", "Booking #" + bookingId + " has been cancelled.");
            } else {
                request.setAttribute("errorMessage", "Booking could not be found or does not belong to your account.");
            }
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Database error while cancelling booking: " + e.getMessage());
            request.getRequestDispatcher("mybooking.jsp").forward(request, response);
        }
    }
}