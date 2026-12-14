<%@page import="java.sql.ResultSet"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.Connection"%>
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

    String fname = "";
    String lname = "";
    int totalBookings = 0;

    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        String studentSql = "SELECT STUDENT_FNAME, STUDENT_LNAME FROM STUDENTS WHERE STUDENT_ID = ?";
        stmt = conn.prepareStatement(studentSql);
        stmt.setInt(1, loggedInStudentId);
        rs = stmt.executeQuery();

        if (rs.next()) {
            fname = rs.getString("STUDENT_FNAME") != null ? rs.getString("STUDENT_FNAME") : "";
            lname = rs.getString("STUDENT_LNAME") != null ? rs.getString("STUDENT_LNAME") : "";
        }

        if (rs != null) { rs.close(); rs = null; }
        if (stmt != null) { stmt.close(); stmt = null; }

        String countSql = "SELECT COUNT(*) AS TOTAL FROM BOOKINGS WHERE STUDENT_ID = ?";
        stmt = conn.prepareStatement(countSql);
        stmt.setInt(1, loggedInStudentId);
        rs = stmt.executeQuery();

        if (rs.next()) {
            totalBookings = rs.getInt("TOTAL");
        }
    } catch (Exception e) {
        request.setAttribute("errorMessage", "Unable to load profile details: " + e.getMessage());
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception ignored) {}
        if (stmt != null) try { stmt.close(); } catch (Exception ignored) {}
        if (conn != null) try { conn.close(); } catch (Exception ignored) {}
    }
%>

<jsp:include page="includes/header.jsp" />

<style>
    .profile-page {
        background-color: #f5f7fa;
        min-height: 65vh;
        padding: 45px 20px 60px;
    }

    .profile-page .profile-container {
        max-width: 900px;
        margin: 0 auto;
    }

    .profile-page .page-header {
        background-color: #ff5a5f;
        color: #ffffff;
        padding: 28px 30px;
        border-radius: 12px;
        margin-bottom: 30px;
        box-shadow: 0 5px 15px rgba(255, 90, 95, 0.15);
    }

    .profile-page .page-header h1 {
        color: #ffffff;
        font-size: 28px;
        font-weight: 700;
        margin: 0 0 8px;
    }

    .profile-page .page-header p {
        color: #ffffff;
        margin: 0;
        font-size: 15px;
    }

    .profile-page .content-card {
        background-color: #ffffff;
        border-radius: 12px;
        padding: 30px;
        margin-bottom: 25px;
        box-shadow: 0 4px 16px rgba(0, 0, 0, 0.06);
    }

    .profile-page .content-card h2 {
        color: #203746;
        font-size: 21px;
        font-weight: 600;
        margin: 0 0 22px;
    }

    .profile-page label {
        font-weight: 600;
        color: #203746;
        font-size: 14px;
    }

    .profile-page .form-control {
        border-radius: 8px;
        border: 1px solid #dce1e7;
        height: 44px;
    }

    .profile-page .form-control:focus {
        border-color: #ff5a5f;
        box-shadow: 0 0 0 0.2rem rgba(255, 90, 95, 0.15);
    }

    .profile-page .btn-save {
        background-color: #ff5a5f;
        border-color: #ff5a5f;
        color: #ffffff;
        font-weight: 600;
        padding: 10px 26px;
        border-radius: 8px;
        transition: background-color 0.2s ease;
    }

    .profile-page .btn-save:hover {
        background-color: #e0484d;
        border-color: #e0484d;
        color: #ffffff;
    }

    .profile-page .stat-box {
        background-color: #fafafa;
        border-left: 4px solid #ff5a5f;
        border-radius: 6px;
        padding: 16px 20px;
    }

    .profile-page .stat-box span {
        display: block;
        color: #666666;
        font-size: 13px;
        margin-bottom: 4px;
    }

    .profile-page .stat-box strong {
        color: #203746;
        font-size: 22px;
        font-weight: 700;
    }
</style>

<main class="profile-page">
    <div class="profile-container">

        <!-- Header Banner -->
        <section class="page-header">
            <h1>My Profile</h1>
            <p>View and update your student account details.</p>
        </section>

        <!-- Alerts -->
        <% String successMessage = (String) request.getAttribute("successMessage"); %>
        <% if (successMessage != null) { %>
            <div class="alert alert-success" role="alert"><%= successMessage %></div>
        <% } %>

        <% String errorMessage = (String) request.getAttribute("errorMessage"); %>
        <% if (errorMessage != null) { %>
            <div class="alert alert-danger" role="alert"><%= errorMessage %></div>
        <% } %>

        <!-- Account Summary -->
        <section class="content-card">
            <h2>Account Summary</h2>
            <div class="row">
                <div class="col-md-6 mb-3 mb-md-0">
                    <div class="stat-box">
                        <span>Student ID</span>
                        <strong><%= loggedInStudentId %></strong>
                    </div>
                </div>
                <div class="col-md-6">
                    <div class="stat-box">
                        <span>Total Room Bookings</span>
                        <strong><%= totalBookings %></strong>
                    </div>
                </div>
            </div>
        </section>

        <!-- Edit Profile Form -->
        <section class="content-card">
            <h2>Personal Information</h2>
            <form action="${pageContext.request.contextPath}/ProfileServlet" method="POST">
                <div class="row">
                    <div class="col-md-6 form-group">
                        <label for="firstName">First Name</label>
                        <input type="text" class="form-control" id="firstName" name="firstName"
                               value="<%= fname %>" required>
                    </div>

                    <div class="col-md-6 form-group">
                        <label for="lastName">Last Name</label>
                        <input type="text" class="form-control" id="lastName" name="lastName"
                               value="<%= lname %>" required>
                    </div>
                </div>

                <div class="row">
                    <div class="col-md-6 form-group">
                        <label for="newPassword">New Password <small class="text-muted">(leave blank to keep current)</small></label>
                        <input type="password" class="form-control" id="newPassword" name="newPassword"
                               placeholder="Enter new password">
                    </div>

                    <div class="col-md-6 form-group">
                        <label for="confirmPassword">Confirm New Password</label>
                        <input type="password" class="form-control" id="confirmPassword" name="confirmPassword"
                               placeholder="Re-enter new password">
                    </div>
                </div>

                <div class="mt-2">
                    <button type="submit" class="btn btn-save">
                        <i class="fa fa-save mr-1" aria-hidden="true"></i> Save Changes
                    </button>
                </div>
            </form>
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