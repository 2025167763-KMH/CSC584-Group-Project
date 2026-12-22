<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    String role = (String) session.getAttribute("role");
    if ("LIBRARIAN".equalsIgnoreCase(role)) {
        response.sendRedirect(request.getContextPath() + "/librarianDashboard.jsp");
        return;
    } else if ("STUDENT".equalsIgnoreCase(role) || session.getAttribute("studentId") != null) {
        response.sendRedirect(request.getContextPath() + "/index.jsp");
        return;
    }

    String errorMessage = (String) request.getAttribute("errorMessage");
    if (errorMessage == null && "unauthorized".equals(request.getParameter("error"))) {
        errorMessage = "You are not authorized to access that page. Please sign in with the appropriate account.";
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Biblio-Space | Sign In</title>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css?family=Open+Sans:300,400,600,700">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/bootstrap.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/font-awesome-4.5.0/css/font-awesome.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/tooplate-style.css">
    <style>
        .login-wrapper {
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 32px 16px;
            background-color: #f5f7fa;
        }
        .login-card {
            width: 100%;
            max-width: 440px;
            background: #ffffff;
            padding: 36px 32px;
            border-radius: 12px;
            box-shadow: 0 8px 24px rgba(32, 55, 70, 0.12);
        }
        .login-card h1 {
            color: #203746;
            font-size: 26px;
            font-weight: 700;
            margin-bottom: 6px;
        }
        .btn-login {
            background-color: #ff5a5f;
            border-color: #ff5a5f;
            color: #ffffff;
            font-weight: 600;
            padding: 11px 16px;
            border-radius: 8px;
        }
        .btn-login:hover {
            background-color: #e0484d;
            border-color: #e0484d;
            color: #ffffff;
        }
    </style>
</head>
<body>
    <div class="login-wrapper">
        <div class="login-card">
            <div class="text-center mb-4">
                <i class="fa fa-book" style="font-size: 3rem; color: #ff5a5f; margin-bottom: 10px;"></i>
                <h1>Biblio-Space</h1>
                <p class="text-muted mb-0">Enter your ID and password to access your portal.</p>
            </div>

            <% if (errorMessage != null) { %>
                <div class="alert alert-danger" role="alert"><%= errorMessage %></div>
            <% } %>

            <form action="${pageContext.request.contextPath}/LoginServlet" method="post" autocomplete="off">
                <div class="form-group mb-3">
                    <label for="studentId" style="font-weight: 600; color: #203746;">Student / Librarian ID</label>
                    <div class="input-group">
                        <div class="input-group-prepend">
                            <span class="input-group-text"><i class="fa fa-id-card-o"></i></span>
                        </div>
                        <input
                            type="number"
                            class="form-control"
                            id="studentId"
                            name="studentId"
                            placeholder="e.g. 2024123456 or 1"
                            required
                            autofocus>
                    </div>
                </div>

                <div class="form-group mb-4">
                    <label for="password" style="font-weight: 600; color: #203746;">Password</label>
                    <div class="input-group">
                        <div class="input-group-prepend">
                            <span class="input-group-text"><i class="fa fa-lock"></i></span>
                        </div>
                        <input
                            type="password"
                            class="form-control"
                            id="password"
                            name="password"
                            placeholder="Enter your password"
                            required>
                    </div>
                </div>

                <button type="submit" class="btn btn-login btn-block">Sign In</button>
            </form>

            <div class="text-center mt-4" style="font-size: 14px;">
                <span class="text-muted">New student?</span>
                <a href="${pageContext.request.contextPath}/register.jsp" style="color: #203746; font-weight: 600;">Create an account</a>
            </div>
        </div>
    </div>
</body>
</html>