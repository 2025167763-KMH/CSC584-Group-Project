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

@WebServlet("/LoginServlet")
public class LoginServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        String userIdRaw = request.getParameter("studentId");
        String password = request.getParameter("password");

        if (userIdRaw == null || userIdRaw.trim().isEmpty()
                || password == null || password.isEmpty()) {
            request.setAttribute("errorMessage", "Please enter both your ID and password.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
            return;
        }

        int userId;
        try {
            userId = Integer.parseInt(userIdRaw.trim());
        } catch (NumberFormatException e) {
            request.setAttribute("errorMessage", "Invalid ID or password.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
            return;
        }

        String librarianSql = "SELECT LIBRARIAN_ID, LIBRARIAN_FNAME, LIBRARIAN_LNAME "
                + "FROM APP.LIBRARIANS WHERE LIBRARIAN_ID = ? AND PASSWORD = ?";
        String studentSql = "SELECT STUDENT_ID, STUDENT_FNAME, STUDENT_LNAME "
                + "FROM APP.STUDENTS WHERE STUDENT_ID = ? AND PASSWORD = ?";

        try (Connection conn = DBConnection.getConnection()) {
            // 1. Check librarians first so seeded admin/librarian IDs take precedence
            try (PreparedStatement libStmt = conn.prepareStatement(librarianSql)) {
                libStmt.setInt(1, userId);
                libStmt.setString(2, password);
                try (ResultSet rs = libStmt.executeQuery()) {
                    if (rs.next()) {
                        HttpSession existing = request.getSession(false);
                        if (existing != null) {
                            existing.invalidate();
                        }
                        HttpSession session = request.getSession(true);
                        session.setAttribute("role", "LIBRARIAN");
                        session.setAttribute("librarianId", rs.getInt("LIBRARIAN_ID"));
                        session.setAttribute("librarianFname", rs.getString("LIBRARIAN_FNAME"));
                        session.setAttribute("librarianLname", rs.getString("LIBRARIAN_LNAME"));
                        response.sendRedirect(request.getContextPath() + "/librarianDashboard.jsp");
                        return;
                    }
                }
            }

            // 2. Otherwise authenticate against APP.STUDENTS
            try (PreparedStatement stuStmt = conn.prepareStatement(studentSql)) {
                stuStmt.setInt(1, userId);
                stuStmt.setString(2, password);
                try (ResultSet rs = stuStmt.executeQuery()) {
                    if (rs.next()) {
                        HttpSession existing = request.getSession(false);
                        if (existing != null) {
                            existing.invalidate();
                        }
                        HttpSession session = request.getSession(true);
                        session.setAttribute("role", "STUDENT");
                        session.setAttribute("studentId", rs.getInt("STUDENT_ID"));
                        session.setAttribute("studentFname", rs.getString("STUDENT_FNAME"));
                        session.setAttribute("studentLname", rs.getString("STUDENT_LNAME"));
                        response.sendRedirect(request.getContextPath() + "/index.jsp");
                        return;
                    }
                }
            }

            request.setAttribute("errorMessage", "Invalid ID or password.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Database error while logging in.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
        }
    }
}