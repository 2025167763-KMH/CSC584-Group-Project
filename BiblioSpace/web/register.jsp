<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Biblio-Space - Student Registration</title>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css?family=Open+Sans:300,400,600,700">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/bootstrap.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/font-awesome-4.7.0/css/font-awesome.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/tooplate-style.css">
</head>
<body>

    <!-- Registration Section -->
    <div class="tm-section tm-bg-img" style="min-height: 100vh; background-image: url('${pageContext.request.contextPath}/img/bg-img-1.jpg'); background-size: cover; background-position: center; display: flex; align-items: center; justify-content: center;">
        
        <!-- Centered Registration Card -->
        <div class="register-card" style="background: white; padding: 40px; border-radius: 10px; width: 100%; max-width: 500px; box-shadow: 0 10px 30px rgba(0,0,0,0.5); margin: 40px 15px;">
            
            <div class="text-center mb-4">
                <i class="fa fa-user-plus" style="font-size: 3.5rem; color: #ff5a5f; margin-bottom: 12px;"></i>
                <h2 class="font-weight-bold" style="color: #333;">Create Account</h2>
                <p class="text-muted">Register with your Student ID to start booking discussion rooms.</p>
            </div>

            <!-- Routes to RegisterServlet -->
            <% String errorMessage = (String) request.getAttribute("errorMessage"); %>
            <% if (errorMessage != null) { %>
                <div class="alert alert-danger" role="alert">
                    <%= errorMessage %>
                </div>
<% } %>
            <form action="RegisterServlet" method="POST">
                
                <!-- Student ID (Matches INT student_ID PK in ERD) -->
                <div class="form-group mb-3">
                    <label for="studentId" style="font-weight: 600; color: #555;">Student ID</label>
                    <div class="input-group">
                        <div class="input-group-prepend">
                            <span class="input-group-text" style="background: #ffebeb; border: none; color: #ff5a5f;"><i class="fa fa-id-badge"></i></span>
                        </div>
                        <input type="number" class="form-control" id="studentId" name="studentId" placeholder="e.g. 2024123456" required style="border: 1px solid #ddd; padding: 10px 15px;">
                    </div>
                </div>

                <!-- First Name & Last Name Side-by-Side (Matches student_Fname & student_Lname) -->
                <div class="form-row mb-3">
                    <div class="col-md-6 mb-3 mb-md-0">
                        <label for="firstName" style="font-weight: 600; color: #555;">First Name</label>
                        <input type="text" class="form-control" id="firstName" name="firstName" placeholder="First Name" required style="border: 1px solid #ddd; padding: 10px 15px;">
                    </div>
                    <div class="col-md-6">
                        <label for="lastName" style="font-weight: 600; color: #555;">Last Name</label>
                        <input type="text" class="form-control" id="lastName" name="lastName" placeholder="Last Name" required style="border: 1px solid #ddd; padding: 10px 15px;">
                    </div>
                </div>

                <!-- Password Field -->
                <div class="form-group mb-3">
                    <label for="password" style="font-weight: 600; color: #555;">Password</label>
                    <div class="input-group">
                        <div class="input-group-prepend">
                            <span class="input-group-text" style="background: #ffebeb; border: none; color: #ff5a5f;"><i class="fa fa-lock"></i></span>
                        </div>
                        <input type="password" class="form-control" id="password" name="password" placeholder="Create a password" required style="border: 1px solid #ddd; padding: 10px 15px;">
                    </div>
                </div>

                <!-- Confirm Password Field -->
                <div class="form-group mb-4">
                    <label for="confirmPassword" style="font-weight: 600; color: #555;">Confirm Password</label>
                    <div class="input-group">
                        <div class="input-group-prepend">
                            <span class="input-group-text" style="background: #ffebeb; border: none; color: #ff5a5f;"><i class="fa fa-check-circle"></i></span>
                        </div>
                        <input type="password" class="form-control" id="confirmPassword" name="confirmPassword" placeholder="Re-enter your password" required style="border: 1px solid #ddd; padding: 10px 15px;">
                    </div>
                </div>

                <!-- Submit Button -->
                <button type="submit" class="btn btn-primary btn-block" style="background-color: #ff5a5f; border-color: #ff5a5f; padding: 12px; border-radius: 5px; font-weight: bold; font-size: 1.1rem; text-transform: uppercase;">
                    Register
                </button>
            </form>

            <!-- Route Back to Login -->
            <div class="text-center mt-4">
                <p class="text-muted" style="margin-bottom: 5px;">Already have an account?</p>
                <a href="${pageContext.request.contextPath}/login.jsp" style="color: #ff5a5f; font-weight: bold; text-decoration: none;">Log in here</a>
            </div>
            
        </div>
    </div>

<jsp:include page="includes/footer.jsp" />