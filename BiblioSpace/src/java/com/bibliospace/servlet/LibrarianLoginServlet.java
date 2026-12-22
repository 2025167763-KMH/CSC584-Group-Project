package com.bibliospace.servlet;

import com.bibliospace.util.DBConnection;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/LibrarianLoginServlet")
public class LibrarianLoginServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String librarianIdRaw = request.getParameter("librarianId");
        String password = request.getParameter("password");

        if (librarianIdRaw == null || librarianIdRaw.trim().isEmpty()
                || password == null || password.trim().isEmpty()) {
            request.setAttribute("errorMessage", "Please enter both Librarian ID and password.");
            request.getRequestDispatcher("librarianLogin.jsp").forward(request, response);
            return;
        }

        int librarianId;
        try {
            librarianId = Integer.parseInt(librarianIdRaw.trim());
        } catch (NumberFormatException e) {
            request.setAttribute("errorMessage", "Librarian ID must be a valid number.");
            request.getRequestDispatcher("librarianLogin.jsp").forward(request, response);
            return;
        }

        String sql = "SELECT LIBRARIAN_ID, LIBRARIAN_FNAME, LIBRARIAN_LNAME FROM LIBRARIANS "
                   + "WHERE LIBRARIAN_ID = ? AND PASSWORD = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setInt(1, librarianId);
            stmt.setString(2, password);

            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    HttpSession session = request.getSession(true);
                    session.setAttribute("librarianId", rs.getInt("LIBRARIAN_ID"));
                    session.setAttribute("librarianFname", rs.getString("LIBRARIAN_FNAME"));
                    session.setAttribute("librarianLname", rs.getString("LIBRARIAN_LNAME"));
                    response.sendRedirect(request.getContextPath() + "/librarianDashboard.jsp");
                } else {
                    request.setAttribute("errorMessage", "Invalid Librarian ID or password.");
                    request.getRequestDispatcher("librarianLogin.jsp").forward(request, response);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Database error: " + e.getMessage());
            request.getRequestDispatcher("librarianLogin.jsp").forward(request, response);
        }
    }
}