class ConstantVariables {
 static String emailPattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,4}$';
 static final RegExp emailRegExp = RegExp(emailPattern);
}