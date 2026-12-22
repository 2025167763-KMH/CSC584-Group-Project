package com.bibliospace.filter;

import java.io.IOException;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.annotation.WebFilter;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebFilter(
        filterName = "AuthFilter",
        urlPatterns = {
            "/dashboard.jsp",
            "/mybooking.jsp",
            "/editprofile.jsp",
            "/BookingServlet",
            "/librarianDashboard.jsp",
            "/analytics.jsp",
            "/RoomStatusServlet"
        }
)
public class AuthFilter implements Filter {

    private static final Set<String> LIBRARIAN_ONLY_PATHS = new HashSet<>(Arrays.asList(
            "/librarianDashboard.jsp",
            "/analytics.jsp",
            "/RoomStatusServlet"
    ));

    private static final Set<String> STUDENT_ONLY_PATHS = new HashSet<>(Arrays.asList(
            "/dashboard.jsp",
            "/mybooking.jsp",
            "/editprofile.jsp",
            "/BookingServlet"
    ));

    @Override
    public void init(FilterConfig filterConfig) throws ServletException {
        // No initialization required
    }

    @Override
    public void doFilter(ServletRequest req, ServletResponse res, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest request = (HttpServletRequest) req;
        HttpServletResponse response = (HttpServletResponse) res;

        // Prevent browser back-button caching on protected pages
        response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
        response.setHeader("Pragma", "no-cache");
        response.setDateHeader("Expires", 0);

        String contextPath = request.getContextPath();
        String requestUri = request.getRequestURI();
        String path = requestUri.startsWith(contextPath)
                ? requestUri.substring(contextPath.length())
                : requestUri;

        HttpSession session = request.getSession(false);
        String role = (session != null) ? (String) session.getAttribute("role") : null;
        Integer studentId = (session != null) ? (Integer) session.getAttribute("studentId") : null;
        Integer librarianId = (session != null) ? (Integer) session.getAttribute("librarianId") : null;

        // Backward-compatibility for older student sessions that only set studentId
        if (role == null && studentId != null) {
            role = "STUDENT";
        }

        if (LIBRARIAN_ONLY_PATHS.contains(path)) {
            if ("LIBRARIAN".equalsIgnoreCase(role) && librarianId != null) {
                chain.doFilter(req, res);
                return;
            }
            if (role != null) {
                response.sendRedirect(contextPath + "/login.jsp?error=unauthorized");
            } else {
                response.sendRedirect(contextPath + "/login.jsp");
            }
            return;
        }

        if (STUDENT_ONLY_PATHS.contains(path)) {
            if ("STUDENT".equalsIgnoreCase(role) && studentId != null) {
                chain.doFilter(req, res);
                return;
            }
            if ("LIBRARIAN".equalsIgnoreCase(role) && librarianId != null) {
                response.sendRedirect(contextPath + "/librarianDashboard.jsp");
                return;
            }
            response.sendRedirect(contextPath + "/login.jsp");
            return;
        }

        chain.doFilter(req, res);
    }

    @Override
    public void destroy() {
        // No cleanup required
    }
}