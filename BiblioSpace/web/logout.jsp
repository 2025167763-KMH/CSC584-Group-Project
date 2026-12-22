<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    // Prevent browsers from caching protected pages after logout
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    // Destroy the active session if one exists
    if (session != null) {
        session.invalidate();
    }

    // Redirect back to the login page
    response.sendRedirect(request.getContextPath() + "/login.jsp");
    return;
%>