package com.bibliospace.servlet;

import com.bibliospace.util.DBConnection;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/ProfileServlet")
public class ProfileServlet extends HttpServlet {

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

        String firstNameRaw = request.getParameter("firstName");
        String lastNameRaw = request.getParameter("lastName");
        String newPassword = request.getParameter("newPassword");
        String confirmPassword = request.getParameter("confirmPassword");

        String firstName = (firstNameRaw != null) ? firstNameRaw.trim() : "";
        String lastName = (lastNameRaw != null) ? lastNameRaw.trim() : "";

        if (firstName.isEmpty() || lastName.isEmpty()) {
            request.setAttribute("errorMessage", "First name and last name are required.");
            request.getRequestDispatcher("profile.jsp").forward(request, response);
            return;
        }

        boolean wantsPasswordChange = (newPassword != null && !newPassword.isEmpty())
                || (confirmPassword != null && !confirmPassword.isEmpty());

        if (wantsPasswordChange) {
            if (newPassword == null || newPassword.length() < 4) {
                request.setAttribute("errorMessage", "New password must be at least 4 characters long.");
                request.getRequestDispatcher("profile.jsp").forward(request, response);
                return;
            }
            if (!newPassword.equals(confirmPassword)) {
                request.setAttribute("errorMessage", "New password and confirmation password do not match.");
                request.getRequestDispatcher("profile.jsp").forward(request, response);
                return;
            }
        }

        Connection conn = null;
        PreparedStatement stmt = null;

        try {
            conn = DBConnection.getConnection();

            String updateNameSql = "UPDATE STUDENTS SET STUDENT_FNAME = ?, STUDENT_LNAME = ? WHERE STUDENT_ID = ?";
            stmt = conn.prepareStatement(updateNameSql);
            stmt.setString(1, firstName);
            stmt.setString(2, lastName);
            stmt.setInt(3, studentId);
            stmt.executeUpdate();

            if (wantsPasswordChange) {
                if (stmt != null) { stmt.close(); stmt = null; }
                String updatePassSql = "UPDATE STUDENTS SET PASSWORD = ? WHERE STUDENT_ID = ?";
                stmt = conn.prepareStatement(updatePassSql);
                stmt.setString(1, newPassword);
                stmt.setInt(2, studentId);
                stmt.executeUpdate();
            }

            session.setAttribute("studentFname", firstName);
            session.setAttribute("studentLname", lastName);

            request.setAttribute("successMessage", wantsPasswordChange
                    ? "Profile and password updated successfully!"
                    : "Profile updated successfully!");
            request.getRequestDispatcher("profile.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Database error while updating profile: " + e.getMessage());
            request.getRequestDispatcher("profile.jsp").forward(request, response);
        } finally {
            if (stmt != null) try { stmt.close(); } catch (Exception ignored) {}
            if (conn != null) try { conn.close(); } catch (Exception ignored) {}
        }
    }
}