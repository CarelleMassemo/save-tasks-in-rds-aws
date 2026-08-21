package tech.jason.todo_list.exception;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import tech.jason.todo_list.dto.FormatError;

@RestControllerAdvice
public class GlobalExceptionHandler {


    @ExceptionHandler(TaskNotFoundException.class)
    public ResponseEntity<FormatError> handNotTaskHandelException(TaskNotFoundException ex){
        FormatError error = new FormatError(
                HttpStatus.NOT_FOUND.value(),
                ex.getMessage()
        );
        return new ResponseEntity<>(error, HttpStatus.NOT_FOUND);
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<FormatError> handelGlobalException(Exception ex){
        FormatError error = new FormatError(
                HttpStatus.INTERNAL_SERVER_ERROR.value(),
                " Une Erreur interne est survenue sur le serveur "
        );
        return new  ResponseEntity<>(error, HttpStatus.INTERNAL_SERVER_ERROR);
    }

}
